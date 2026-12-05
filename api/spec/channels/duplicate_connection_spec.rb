# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/duplicate-connection.md
RSpec.describe AudioWebSocketMiddleware do
  let(:middleware) { described_class.new(->(_env) { [200, {}, ['ok']] }) }
  let(:org) { create_org('org-dup') }
  let(:session) { create_dataset(org).session }
  let(:close_event) { Struct.new(:code).new(1006) }
  let(:timers) { [] }

  def new_socket
    sent = []
    ws = double('browser_ws', close: nil)
    allow(ws).to receive(:send) { |json| sent << JSON.parse(json) }
    [ws, sent]
  end

  def open_connection(ws)
    state = described_class::ConnectionState.new
    state.gemini_client = instance_double(Gemini::LiveClient, supersede!: nil, close: nil)
    allow(middleware).to receive(:authenticate_and_load).and_return([session, nil])
    allow(middleware).to receive(:connect_to_gemini)
    middleware.send(:handle_browser_open, {}, session.id.to_s, ws, state)
    state
  end

  before do
    allow(EM::Timer).to receive(:new) do |*_args, &block|
      timers << block
      double('timer', cancel: nil)
    end
  end

  it 'tells the first socket it was replaced and closes it when a second one opens' do
    first_ws, first_sent = new_socket
    second_ws, = new_socket
    open_connection(first_ws)

    open_connection(second_ws)

    expect(first_sent.map { |m| m['code'] }).to include('replaced')
    expect(first_ws).to have_received(:close)
  end

  it 'closes the first model client without handing over its text' do
    first_ws, = new_socket
    second_ws, = new_socket
    first_state = open_connection(first_ws)

    open_connection(second_ws)

    expect(first_state.gemini_client).to have_received(:supersede!).with(flush: false)
    expect(first_state.gemini_client).to have_received(:close)
  end

  it 'does not schedule the end of the session when the replaced socket closes' do
    first_ws, = new_socket
    second_ws, = new_socket
    first_state = open_connection(first_ws)
    open_connection(second_ws)

    middleware.send(:handle_browser_close, close_event, first_ws, first_state, session.id.to_s)

    expect(timers).to be_empty
  end

  it 'does not end the session when the grace period of a closed socket expires while a new connection runs' do
    allow(Thread).to receive(:new) { |&block| block.call }
    allow(EM).to receive(:schedule) { |&block| block.call }
    allow(Sessions::EndHandler).to receive(:new).and_return(instance_double(Sessions::EndHandler, call: nil))
    session.update_columns(status: 'active', ended_at: nil, end_reason: nil)
    first_ws, = new_socket
    second_ws, = new_socket
    first_state = open_connection(first_ws)
    middleware.send(:handle_browser_close, close_event, first_ws, first_state, session.id.to_s)
    open_connection(second_ws)

    timers.each(&:call)

    expect(Sessions::EndHandler).not_to have_received(:new)
  end

  it 'ends the session when the grace period expires and nobody reconnected (control)' do
    allow(Thread).to receive(:new) { |&block| block.call }
    allow(EM).to receive(:schedule) { |&block| block.call }
    allow(Sessions::EndHandler).to receive(:new).and_return(instance_double(Sessions::EndHandler, call: nil))
    ws, = new_socket
    state = open_connection(ws)
    state.session.update_columns(status: 'active')
    middleware.send(:handle_browser_close, close_event, ws, state, session.id.to_s)

    timers.each(&:call)

    expect(Sessions::EndHandler).to have_received(:new)
  end

  it 'still schedules the grace timer when a single connection closes (control)' do
    ws, = new_socket
    state = open_connection(ws)

    middleware.send(:handle_browser_close, close_event, ws, state, session.id.to_s)

    expect(timers.size).to eq(1)
  end
end
