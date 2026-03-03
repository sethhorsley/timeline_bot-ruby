# frozen_string_literal: true

module TimelineBot
  # Configuration object for TimelineBot client.
  #
  # @example Basic configuration
  #   TimelineBot.configure do |config|
  #     config.api_key = ENV['TIMELINEBOT_API_KEY']
  #     config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  #     config.api_url = 'https://app.timelinebot.io'
  #   end
  #
  class Configuration
    # @return [String, nil] TimelineBot API key for authentication
    attr_accessor :api_key

    # @return [String, nil] TimelineBot project ID
    attr_accessor :project_id

    # @return [String] TimelineBot API base URL
    attr_accessor :api_url

    # @return [Integer] Number of events to buffer before sending (default: 100)
    attr_accessor :buffer_size

    # @return [Integer] Interval in seconds to flush buffer (default: 10)
    attr_accessor :flush_interval

    # @return [Boolean] Whether to send events asynchronously (default: true)
    attr_accessor :async

    # @return [Boolean] Whether TimelineBot is enabled (default: true)
    attr_accessor :enabled

    # @return [Array<Symbol>] Log levels to track (default: all levels)
    attr_accessor :log_levels

    # @return [Boolean] Auto-track Rails logs (default: true when in Rails)
    attr_accessor :auto_track_logs

    # @return [Boolean] Auto-track Rails errors (default: true when in Rails)
    attr_accessor :auto_track_errors

    # @return [Boolean] Auto-track Rails requests (default: true when in Rails)
    attr_accessor :auto_track_requests

    # @return [Hash] Additional default metadata to include with all events
    attr_accessor :default_metadata

    # @return [Symbol, nil] Provider integration (:honeybadger, :appsignal, :sentry)
    attr_accessor :provider

    # @return [Hash] Provider-specific configuration
    attr_accessor :provider_config

    # @return [Proc, nil] Before send callback
    attr_accessor :before_send

    # Initialize a new Configuration with default values.
    def initialize
      @api_key = nil
      @project_id = nil
      @api_url = ENV.fetch('TIMELINEBOT_URL', 'https://app.timelinebot.io')
      @buffer_size = 100
      @flush_interval = 10
      @async = true
      @enabled = true
      @log_levels = %i[debug info warn error fatal]
      @auto_track_logs = true
      @auto_track_errors = true
      @auto_track_requests = true
      @default_metadata = {}
      @provider = nil
      @provider_config = {}
      @before_send = nil
    end

    # Check if TimelineBot is enabled and properly configured.
    #
    # @return [Boolean] true if enabled and has required credentials
    def enabled?
      @enabled && api_key && project_id
    end

    # Check if async mode is enabled.
    #
    # @return [Boolean]
    def async?
      @async
    end

    # Check if automatic log tracking is enabled.
    #
    # @return [Boolean]
    def auto_track_logs?
      @auto_track_logs && enabled?
    end

    # Check if automatic error tracking is enabled.
    #
    # @return [Boolean]
    def auto_track_errors?
      @auto_track_errors && enabled?
    end

    # Check if automatic request tracking is enabled.
    #
    # @return [Boolean]
    def auto_track_requests?
      @auto_track_requests && enabled?
    end

    # Check if a log level should be tracked.
    #
    # @param level [Symbol, String] log level to check
    # @return [Boolean]
    def track_log_level?(level)
      @log_levels.include?(level.to_sym)
    end

    # Validate configuration and raise errors if invalid.
    #
    # @raise [ConfigurationError] if configuration is invalid
    # @return [void]
    def validate!
      raise ConfigurationError, 'api_key is required' if @enabled && !api_key
      raise ConfigurationError, 'project_id is required' if @enabled && !project_id
      raise ConfigurationError, 'buffer_size must be positive' if buffer_size <= 0
      raise ConfigurationError, 'flush_interval must be positive' if flush_interval <= 0

      return unless @provider && !%i[honeybadger appsignal sentry].include?(@provider)

      raise ConfigurationError, "Invalid provider: #{@provider}. Must be :honeybadger, :appsignal, or :sentry"
    end

    # Get the provider instance.
    #
    # @return [Providers::Base, nil]
    def provider_instance
      return nil unless @provider

      @provider_instance ||= begin
        require_relative "providers/#{@provider}"
        provider_class = Providers.const_get(@provider.to_s.capitalize)
        provider_class.new(@provider_config)
      rescue LoadError, NameError => e
        warn "TimelineBot: Failed to load provider #{@provider}: #{e.message}"
        nil
      end
    end
  end
end
