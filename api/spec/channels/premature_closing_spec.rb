# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/premature-closing-detection.md
RSpec.describe AudioWebSocketMiddleware do
  let(:middleware) { described_class.new(->(_env) { [200, {}, ['ok']] }) }
  let(:org) { create_org('org-close') }
  let(:session) do
    create_dataset(org).session.tap do |s|
      s.update_columns(status: 'active', started_at: 1.minute.ago, ended_at: nil, end_reason: nil)
    end
  end
  let(:browser_ws) { double('browser_ws', send: nil) }
  let(:state) { described_class::ConnectionState.new.tap { |st| st.session = session } }
  let(:timers) { [] }

  before do
    allow(Thread).to receive(:new) { |&block| block.call }
    allow(EM).to receive(:schedule) { |&block| block.call }
    allow(EM).to receive(:add_timer) { |delay, &block| timers << [delay, block] }
  end

  def say(text)
    middleware.send(:build_on_output_transcription, browser_ws, state, session).call(text)
  end

  it 'does not schedule an end when the model says a closing phrase before any closing signal' do
    say('Thank you for your time, good luck with everything.')

    expect(state.coverage_pending).to be_falsey
    expect(timers.map(&:first)).not_to include(15)
  end

  it 'schedules the end when all skills are covered (control)' do
    state.coverage_pending = true

    say('Thank you for your time, good luck with everything.')

    expect(timers.map(&:first)).to include(15)
  end

  it 'schedules the end after a wrap-up signal was injected' do
    state.wrap_up_injected = true

    say('Thank you for your time, good luck with everything.')

    expect(timers.map(&:first)).to include(15)
  end

  it 'schedules the end after the one-minute time warning was sent' do
    state.sent_time_warnings.add(:warn_60)

    say('Thank you for your time, good luck with everything.')

    expect(timers.map(&:first)).to include(15)
  end

  it 'ignores ordinary text that is not a closing phrase (control)' do
    say('Can you tell me more about how you structured that service?')

    expect(timers).to be_empty
  end
end
