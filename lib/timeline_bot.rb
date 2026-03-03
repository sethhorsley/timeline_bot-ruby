# frozen_string_literal: true

require_relative 'timeline_bot/version'
require_relative 'timeline_bot/configuration'
require_relative 'timeline_bot/context'
require_relative 'timeline_bot/client'
require_relative 'timeline_bot/buffer'
require_relative 'timeline_bot/worker'
require_relative 'timeline_bot/event_builders/log_event'
require_relative 'timeline_bot/event_builders/error_event'
require_relative 'timeline_bot/event_builders/custom_event'
require_relative 'timeline_bot/event_builders/replay_snapshot'
require_relative 'timeline_bot/tracking'

# Load Rails integration if Rails is available
require_relative 'timeline_bot/railtie' if defined?(Rails::Railtie)

# TimelineBot observability client for Ruby/Rails applications.
#
# Provides simple integration for pushing logs, errors, custom events,
# and session replays to the TimelineBot platform.
#
# @example Basic configuration
#   TimelineBot.configure do |config|
#     config.api_key = ENV['TIMELINEBOT_API_KEY']
#     config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
#   end
#
# @example Logging
#   TimelineBot.log(:error, "Payment failed", source: "PaymentService")
#
# @example Error tracking
#   TimelineBot.track_error(exception, context: {user_id: 123})
#
# @example Custom events
#   TimelineBot.track_event("user.signup", {plan: "premium"})
#
module TimelineBot
  class Error < StandardError; end
  class ConfigurationError < Error; end

  class << self
    # Configure TimelineBot with API credentials and options.
    #
    # @yield [Configuration] configuration object to set options
    # @return [Configuration] the configuration object
    #
    # @example
    #   TimelineBot.configure do |config|
    #     config.api_key = ENV['TIMELINEBOT_API_KEY']
    #     config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
    #     config.async = true
    #     config.buffer_size = 100
    #   end
    #
    def configure
      yield configuration
    end

    # Returns the current configuration object.
    #
    # @return [Configuration]
    def configuration
      @configuration ||= Configuration.new
    end

    # Log a message to TimelineBot.
    #
    # @param level [Symbol, String] log level (:debug, :info, :warn, :error, :fatal)
    # @param message [String] log message
    # @param source [String, nil] optional source identifier
    # @param metadata [Hash] optional metadata hash
    # @param options [Hash] optional correlation IDs and other options
    # @return [void]
    #
    # @example
    #   TimelineBot.log(:error, "Database connection failed",
    #                   source: "ActiveRecord",
    #                   metadata: {pool_size: 5})
    #
    def log(level, message, source: nil, metadata: {}, **options)
      return unless enabled?

      event = EventBuilders::LogEvent.build(level, message, source: source, metadata: metadata, **options)
      enqueue(event)
    end

    # Track an exception/error to TimelineBot.
    #
    # @param exception [Exception] the exception to track
    # @param context [Hash] optional context hash
    # @param handled [Boolean] whether the exception was handled
    # @param options [Hash] optional correlation IDs and other options
    # @return [void]
    #
    # @example
    #   begin
    #     risky_operation
    #   rescue => e
    #     TimelineBot.track_error(e, context: {user_id: current_user.id})
    #     raise
    #   end
    #
    def track_error(exception, context: {}, handled: true, **options)
      return unless enabled?

      event = EventBuilders::ErrorEvent.build(exception, context: context, handled: handled, **options)
      enqueue(event)
    end

    # Track a custom event to TimelineBot.
    #
    # @param name [String] event name (e.g., "user.signup", "checkout.completed")
    # @param properties [Hash] event properties
    # @param options [Hash] optional user_id, correlation IDs, and other options
    # @return [void]
    #
    # @example
    #   TimelineBot.track_event("checkout.completed", {
    #     order_id: order.id,
    #     total: 99.99,
    #     items: 3
    #   })
    #
    def track_event(name, properties = {}, **options)
      return unless enabled?

      event = EventBuilders::CustomEvent.build(name, properties, **options)
      enqueue(event)
    end

    # Track a session replay snapshot to TimelineBot.
    #
    # @param type [Symbol, String] snapshot type (:click, :navigation, :input, etc.)
    # @param session_id [String] session identifier
    # @param payload [Hash] snapshot payload data
    # @param options [Hash] optional correlation IDs and other options
    # @return [void]
    #
    # @example
    #   TimelineBot.track_snapshot(:click, session.id, {
    #     target: "button#submit",
    #     x: 100,
    #     y: 200
    #   })
    #
    def track_snapshot(type, session_id, payload = {}, **options)
      return unless enabled?

      event = EventBuilders::ReplaySnapshot.build(type, session_id, payload, **options)
      enqueue(event)
    end

    # Set context for the current thread.
    # All subsequent events will include this context automatically.
    #
    # @param context [Hash] context hash with keys like :session_id, :request_id, :user_id, etc.
    # @return [void]
    #
    # @example
    #   TimelineBot.set_context(
    #     session_id: SecureRandom.uuid,
    #     request_id: request.uuid,
    #     user_id: current_user.id
    #   )
    #
    def set_context(**context)
      Context.set(**context)
    end

    # Clear all context for the current thread.
    #
    # @return [void]
    def clear_context
      Context.clear
    end

    # Flush any buffered events immediately.
    # Useful before application shutdown or in tests.
    #
    # @return [void]
    def flush
      buffer&.flush
    end

    # Shutdown TimelineBot, flushing any remaining events.
    # Should be called before application exit.
    #
    # @return [void]
    def shutdown
      worker&.stop
      flush
    end

    private

    def enqueue(event)
      # Merge provider context
      if configuration.provider_instance
        provider_context = configuration.provider_instance.extract_context
        merge_provider_context!(event, provider_context)
      end

      # Call before_send callback
      if configuration.before_send
        result = configuration.before_send.call(event)
        return if result == false || result.nil?
      end

      # Call provider before_event
      return if configuration.provider_instance && !configuration.provider_instance.before_event(event)

      # Send the event
      if configuration.async?
        buffer.push(event)
      else
        send_event_with_callback(event)
      end
    end

    def send_event_with_callback(event)
      result = client.send_event(event)

      # Call provider after_event
      configuration.provider_instance.after_event(event) if result && configuration.provider_instance

      result
    end

    def merge_provider_context!(event, provider_context)
      return if provider_context.empty?

      case event[:type]
      when :log
        event[:payload][:log][:metadata] ||= {}
        event[:payload][:log][:metadata].merge!(provider_context)
      when :error
        event[:payload][:error][:context] ||= {}
        event[:payload][:error][:context].merge!(provider_context)
      when :event
        event[:payload][:event][:properties] ||= {}
        event[:payload][:event][:properties].merge!(provider_context)
      end
    end

    def enabled?
      configuration.enabled?
    end

    def buffer
      @buffer ||= Buffer.new(client, configuration)
    end

    def worker
      @worker ||= Worker.new(buffer, configuration).tap(&:start)
    end

    def client
      @client ||= Client.new(configuration)
    end
  end
end
