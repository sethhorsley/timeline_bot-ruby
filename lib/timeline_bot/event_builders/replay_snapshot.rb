# frozen_string_literal: true

module TimelineBot
  module EventBuilders
    # Builds session replay snapshot payloads for TimelineBot API.
    #
    # @example
    #   event = ReplaySnapshot.build(:click, session_id, {
    #     target: "button#submit",
    #     x: 100,
    #     y: 200
    #   })
    #
    class ReplaySnapshot
      # Build a replay snapshot payload.
      #
      # @param type [Symbol, String] snapshot type (:click, :navigation, :input, etc.)
      # @param session_id [String] session identifier
      # @param payload [Hash] snapshot payload data
      # @param options [Hash] optional correlation IDs and other options
      # @return [Hash] event hash with :type and :payload keys
      def self.build(type, session_id, payload = {}, **options)
        {
          type: :replay,
          payload: {
            replay_snapshot: {
              snapshot_type: type.to_s,
              session_id: session_id || Context.session_id,
              occurred_at: Time.now.utc.iso8601,
              payload: merge_payload(payload),
              **extract_correlation_ids(options)
            }.compact
          }
        }
      end

      private_class_method def self.merge_payload(payload)
        context_metadata = Context.current.except(:session_id, :request_id, :user_id, :trace_id, :span_id)
        default_metadata = TimelineBot.configuration.default_metadata
        default_metadata.merge(context_metadata).merge(payload)
      end

      private_class_method def self.extract_correlation_ids(options)
        {
          request_id: options[:request_id] || Context.request_id,
          user_id: options[:user_id] || Context.user_id,
          trace_id: options[:trace_id] || Context.trace_id,
          span_id: options[:span_id] || Context.span_id
        }.compact
      end
    end
  end
end
