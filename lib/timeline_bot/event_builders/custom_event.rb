# frozen_string_literal: true

module TimelineBot
  module EventBuilders
    # Builds custom event payloads for TimelineBot API.
    #
    # @example
    #   event = CustomEvent.build("checkout.completed", {
    #     order_id: 123,
    #     total: 99.99
    #   })
    #
    class CustomEvent
      # Build a custom event payload.
      #
      # @param name [String] event name (e.g., "user.signup")
      # @param properties [Hash] event properties
      # @param options [Hash] optional user_id, correlation IDs, and other options
      # @return [Hash] event hash with :type and :payload keys
      def self.build(name, properties = {}, **options)
        {
          type: :event,
          payload: {
            event: {
              event_name: name.to_s,
              occurred_at: Time.now.utc.iso8601,
              properties: merge_properties(properties),
              **extract_correlation_ids(options)
            }.compact
          }
        }
      end

      private_class_method def self.merge_properties(properties)
        context_metadata = Context.current.except(:session_id, :request_id, :user_id, :trace_id, :span_id)
        default_metadata = TimelineBot.configuration.default_metadata
        default_metadata.merge(context_metadata).merge(properties)
      end

      private_class_method def self.extract_correlation_ids(options)
        {
          user_id: options[:user_id] || Context.user_id,
          session_id: options[:session_id] || Context.session_id,
          request_id: options[:request_id] || Context.request_id,
          trace_id: options[:trace_id] || Context.trace_id,
          span_id: options[:span_id] || Context.span_id
        }.compact
      end
    end
  end
end
