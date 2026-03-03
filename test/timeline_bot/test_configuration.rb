# frozen_string_literal: true

require 'test_helper'

module TimelineBot
  class TestConfiguration < Minitest::Test
    def test_default_values
      config = Configuration.new

      assert_nil config.api_key
      assert_nil config.project_id
      assert_equal 'https://app.timelinebot.io', config.api_url
      assert_equal 100, config.buffer_size
      assert_equal 10, config.flush_interval
      assert config.async
      assert config.enabled
      assert_equal %i[debug info warn error fatal], config.log_levels
      assert config.auto_track_logs
      assert config.auto_track_errors
      assert config.auto_track_requests
      assert_equal({}, config.default_metadata)
    end

    def test_enabled_predicate_when_enabled_and_configured
      config = Configuration.new
      config.api_key = 'test-key'
      config.project_id = 'test-project'
      config.enabled = true

      assert config.enabled?
    end

    def test_enabled_predicate_when_disabled
      config = Configuration.new
      config.api_key = 'test-key'
      config.project_id = 'test-project'
      config.enabled = false

      refute config.enabled?
    end

    def test_enabled_predicate_when_missing_api_key
      config = Configuration.new
      config.project_id = 'test-project'
      config.enabled = true

      refute config.enabled?
    end

    def test_enabled_predicate_when_missing_project_id
      config = Configuration.new
      config.api_key = 'test-key'
      config.enabled = true

      refute config.enabled?
    end

    def test_async_predicate
      config = Configuration.new

      assert config.async?

      config.async = false
      refute config.async?
    end

    def test_track_log_level_predicate
      config = Configuration.new
      config.log_levels = %i[error fatal]

      assert config.track_log_level?(:error)
      assert config.track_log_level?('error')
      refute config.track_log_level?(:info)
    end

    def test_validate_raises_error_when_api_key_missing
      config = Configuration.new
      config.project_id = 'test-project'
      config.enabled = true

      error = assert_raises(ConfigurationError) { config.validate! }
      assert_match(/api_key is required/, error.message)
    end

    def test_validate_raises_error_when_project_id_missing
      config = Configuration.new
      config.api_key = 'test-key'
      config.enabled = true

      error = assert_raises(ConfigurationError) { config.validate! }
      assert_match(/project_id is required/, error.message)
    end

    def test_validate_raises_error_when_buffer_size_invalid
      config = Configuration.new
      config.api_key = 'test-key'
      config.project_id = 'test-project'
      config.buffer_size = 0

      error = assert_raises(ConfigurationError) { config.validate! }
      assert_match(/buffer_size must be positive/, error.message)
    end

    def test_validate_raises_error_when_flush_interval_invalid
      config = Configuration.new
      config.api_key = 'test-key'
      config.project_id = 'test-project'
      config.flush_interval = -1

      error = assert_raises(ConfigurationError) { config.validate! }
      assert_match(/flush_interval must be positive/, error.message)
    end

    def test_validate_succeeds_when_disabled
      config = Configuration.new
      config.enabled = false

      # Should not raise error even without api_key/project_id
      config.validate!
    end

    def test_api_url_from_env
      ENV['TIMELINEBOT_URL'] = 'https://custom.timelinebot.io'
      config = Configuration.new

      assert_equal 'https://custom.timelinebot.io', config.api_url
    ensure
      ENV.delete('TIMELINEBOT_URL')
    end
  end
end
