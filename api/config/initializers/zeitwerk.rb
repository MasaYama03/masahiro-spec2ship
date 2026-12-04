# frozen_string_literal: true

# These classes are spelled "WebSocket" while their files are named "websocket".
# Without an explicit mapping Zeitwerk expects "Websocket" and eager loading
# (production and CI) raises a NameError.
Rails.autoloaders.main.inflector.inflect(
  'audio_websocket_middleware'    => 'AudioWebSocketMiddleware',
  'coverage_websocket_middleware' => 'CoverageWebSocketMiddleware'
)
