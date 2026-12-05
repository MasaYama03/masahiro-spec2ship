# frozen_string_literal: true

require 'rails_helper'

# Spec: assessment/specs/transcript-fragment-on-close.md
RSpec.describe Gemini::LiveClient do
  let(:inputs)  { [] }
  let(:outputs) { [] }
  let(:client) do
    described_class.new(system_prompt: 'x', api_key: 'test-key',
                        on_input_transcription: ->(text) { inputs << text },
                        on_output_transcription: ->(text) { outputs << text })
  end
  let(:close_event) { Struct.new(:code, :reason).new(1011, 'lost') }

  def hear(kind, text)
    client.send(:handle_message, { serverContent: { kind => { text: text } } }.to_json)
  end

  it 'hands over candidate text still in the buffer when the connection closes' do
    hear('inputTranscription', 'I would use a queue because')

    client.send(:handle_ws_close, close_event)

    expect(inputs).to eq(['I would use a queue because'])
  end

  it 'hands over model text still in the buffer when the connection closes' do
    hear('outputTranscription', 'Can you tell me more about')

    client.send(:handle_ws_close, close_event)

    expect(outputs).to eq(['Can you tell me more about'])
  end

  it 'does not hand a completed turn over again (control)' do
    hear('inputTranscription', 'a full answer')
    client.send(:handle_message, { serverContent: { turnComplete: true } }.to_json)

    client.send(:handle_ws_close, close_event)

    expect(inputs).to eq(['a full answer'])
  end

  it 'hands over buffered text when the client is replaced during a reconnect' do
    hear('inputTranscription', 'half a sentence')

    client.supersede!

    expect(inputs).to eq(['half a sentence'])
  end

  it 'drops the text when told the connection was abandoned' do
    hear('inputTranscription', 'half a sentence')

    client.supersede!(flush: false)

    expect(inputs).to be_empty
  end
end
