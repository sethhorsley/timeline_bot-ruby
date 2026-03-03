# frozen_string_literal: true

module TimelineBot
  module Rails
    # Subscribes to Rails error reporter for automatic exception tracking.
    #
    # Integrates with Rails 7+ error reporting to automatically send
    # exceptions to TimelineBot.
    #
    class ExceptionSubscriber
      # Handle a reported error.
      #
      # Called by Rails.error when an exception is reported.
      #
      # @param error [Exception] the exception that was raised
      # @param handled [Boolean] whether the exception was handled
      # @param severity [Symbol] error severity (:error, :warning, :info)
      # @param context [Hash] additional error context
      # @param source [String, nil] error source
      # @return [void]
      def call(error, handled:, severity:, context:, source: nil)
        return unless TimelineBot.configuration.enabled?
        return unless TimelineBot.configuration.auto_track_errors?

        # Merge context with current TimelineBot context
        full_context = context.merge(
          severity: severity,
          source: source
        ).compact

        TimelineBot.track_error(error, context: full_context, handled: handled)
      rescue StandardError => e
        warn "TimelineBot::Rails::ExceptionSubscriber: Error tracking exception - #{e.class}: #{e.message}"
      end

      # Legacy report method for older Rails versions.
      #
      # @param exception [Exception] the exception to report
      # @param handled [Boolean] whether the exception was handled
      # @param context [Hash] additional error context
      # @return [void]
      def report(exception, handled:, **context)
        call(exception, handled: handled, severity: :error, context: context)
      end
    end
  end
end
