# frozen_string_literal: true

module TimelineBot
  module EventBuilders
    # Builds log event payloads for TimelineBot API.
    #
    # @example
    #   event = LogEvent.build(:error, "Payment failed",
    #                          source: "PaymentService",
    #                          metadata: {order_id: 123})
    #
    class LogEvent
      # Build a log event payload.
      #
      # @param level [Symbol, String] log level
      # @param message [String] log message
      # @param source [String, nil] optional source identifier
      # @param metadata [Hash] optional metadata
      # @param options [Hash] optional correlation IDs and other options
      # @return [Hash] event hash with :type and :payload keys
      def self.build(level, message, source: nil, metadata: {}, **options)
        {
          type: :log,
          payload: {
            log: {
              level: level.to_s,
              message: message.to_s,
              occurred_at: Time.now.utc.iso8601,
              source: source,
              metadata: merge_metadata(metadata),
              **extract_correlation_ids(options)
            }.compact
          }
        }
      end

      private_class_method def self.merge_metadata(metadata)
        context_metadata = Context.current.except(:session_id, :request_id, :user_id, :trace_id, :span_id)
        default_metadata = TimelineBot.configuration.default_metadata
        default_metadata.merge(context_metadata).merge(metadata)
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
