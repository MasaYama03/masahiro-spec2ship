# frozen_string_literal: true

require 'open3'
require 'rails_helper'

# Spec: assessment/specs/boot-and-eager-load.md
RSpec.describe 'Application boot' do
  it 'eager loads every constant without a naming mismatch' do
    expect { Rails.application.eager_load! }.not_to raise_error
  end

  it 'boots with the production environment file' do
    # Production refuses to boot without these, so a boot check must provide them.
    env = {
      'RAILS_ENV' => 'production', 'SECRET_KEY_BASE' => 'boot_check_not_a_real_secret',
      'GEMINI_API_KEY' => 'test-key-not-real', 'GEMINI_LIVE_MODEL' => 'test-model',
      'GEMINI_FLASH_MODEL' => 'test-model', 'GEMINI_PRO_MODEL' => 'test-model'
    }
    output, status = Open3.capture2e(env, 'bundle', 'exec', 'rails', 'runner', 'puts :booted', chdir: Rails.root.to_s)

    expect(status).to be_success, "production boot failed:\n#{output.lines.first(6).join}"
  end
end
