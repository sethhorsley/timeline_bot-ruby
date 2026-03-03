# frozen_string_literal: true

module TimelineBot
  module EventBuilders
    # Builds error event payloads for TimelineBot API.
    #
    # @example
    #   begin
    #     risky_operation
    #   rescue => e
    #     event = ErrorEvent.build(e, context: {user_id: 123})
    #   end
    #
    class ErrorEvent
      # Build an error event payload.
      #
      # @param exception [Exception] the exception to track
      # @param context [Hash] optional context hash
      # @param handled [Boolean] whether the exception was handled
      # @param options [Hash] optional correlation IDs and other options
      # @return [Hash] event hash with :type and :payload keys
      def self.build(exception, context: {}, handled: true, **options)
        {
          type: :error,
          payload: {
            error: {
              error_type: exception.class.name,
              error_message: exception.message,
              stack_trace: extract_stack_trace(exception),
              occurred_at: Time.now.utc.iso8601,
              handled: handled,
              context: merge_context(context),
              **extract_correlation_ids(options)
            }.compact
          }
        }
      end

      private_class_method def self.extract_stack_trace(exception)
        return [] unless exception.backtrace

        exception.backtrace.first(50) # Limit to 50 frames
      end

      private_class_method def self.merge_context(context)
        context_metadata = Context.current.except(:session_id, :request_id, :user_id, :trace_id, :span_id)
        default_metadata = TimelineBot.configuration.default_metadata
        default_metadata.merge(context_metadata).merge(context)
      end

      private_class_method def self.extract_correlation_ids(options)
        {
          session_id: options[:session_id] || Context.session_id,
          request_id: options[:request_id] || Context.request_id,
          user_id: options[:user_id] || Context.user_id,
          trace_id: options[:trace_id] || Context.trace_id,
          span_id: options[:span_id] || Context.span_id
        }.compact
      end
    end
  end
end
