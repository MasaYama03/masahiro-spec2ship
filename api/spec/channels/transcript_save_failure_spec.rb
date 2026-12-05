# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/transcript-save-failure.md
RSpec.describe AudioWebSocketMiddleware do
  let(:middleware) { described_class.new(->(_env) { [200, {}, ['ok']] }) }
  let(:org) { create_org('org-save') }
  let(:session) do
    create_dataset(org).session.tap do |s|
      s.update_columns(status: 'active', started_at: 1.minute.ago, ended_at: nil, end_reason: nil)
    end
  end

  before { allow(middleware).to receive(:sleep) }

  def save(turn_number: 1, text: 'hello')
    middleware.send(:save_transcript_turn, session, turn_number, 'candidate', text)
  end

  def fail_next(times)
    calls = 0
    allow_any_instance_of(TranscriptTurn).to receive(:save!).and_wrap_original do |original, *args, **options|
      calls += 1
      raise ActiveRecord::StatementInvalid, 'connection lost' if calls <= times

      original.call(*args, **options)
    end
  end

  it 'stores the turn on a normal save (control)' do
    expect(save).to be_truthy
    expect(session.transcript_turns.count).to eq(1)
  end

  it 'retries a brief failure and stores the turn' do
    fail_next(1)

    expect(save).to be(true)
    expect(session.transcript_turns.count).to eq(1)
  end

  it 'reports failure when the save keeps failing' do
    fail_next(10)

    expect(save).to be(false)
    expect(session.transcript_turns.count).to eq(0)
  end

  it 'skips a duplicate turn and reports it as saved' do
    save
    expect(save).to be(true)
    expect(session.transcript_turns.count).to eq(1)
  end

  context 'when a candidate turn arrives' do
    let(:sent) { [] }
    let(:browser_ws) { double('browser_ws', send: nil).tap { |ws| allow(ws).to receive(:send) { |json| sent << JSON.parse(json) } } }
    let(:state) { described_class::ConnectionState.new }

    before do
      allow(Thread).to receive(:new) { |&block| block.call }
      allow(EM).to receive(:schedule) { |&block| block.call }
      allow(CoverageAnalyzerWorker).to receive(:perform_async)
    end

    def deliver
      middleware.send(:build_on_input_transcription, browser_ws, state, session).call('my answer')
    end

    it 'queues the coverage analysis and sends no failure message when the save works (control)' do
      deliver

      expect(CoverageAnalyzerWorker).to have_received(:perform_async).once
      expect(sent.map { |m| m['type'] }).not_to include('transcript_save_failed')
    end

    it 'tells the browser and skips the analysis when the save keeps failing' do
      fail_next(10)

      deliver

      expect(CoverageAnalyzerWorker).not_to have_received(:perform_async)
      failure = sent.find { |m| m['type'] == 'transcript_save_failed' }
      expect(failure).to include('speaker' => 'candidate', 'turn_number' => 1)
    end
  end
end
