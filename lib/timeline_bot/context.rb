# frozen_string_literal: true

module TimelineBot
  # Thread-local context storage for correlation IDs and metadata.
  #
  # Allows setting context once per thread/request, and automatically
  # includes it in all events sent from that thread.
  #
  # @example Setting context
  #   TimelineBot::Context.set(
  #     session_id: SecureRandom.uuid,
  #     request_id: request.uuid,
  #     user_id: current_user.id
  #   )
  #
  # @example Accessing context
  #   TimelineBot::Context.session_id # => "abc-123"
  #   TimelineBot::Context.current # => {session_id: "abc-123", request_id: "xyz-789", ...}
  #
  class Context
    # Thread-local storage key
    THREAD_KEY = :timeline_bot_context

    class << self
      # Set context for the current thread.
      #
      # @param context [Hash] context hash with symbol keys
      # @return [Hash] the current context
      def set(**context)
        Thread.current[THREAD_KEY] ||= {}
        Thread.current[THREAD_KEY].merge!(context)
      end

      # Get the current thread's context.
      #
      # @return [Hash] context hash with symbol keys
      def current
        Thread.current[THREAD_KEY] || {}
      end

      # Clear all context for the current thread.
      #
      # @return [void]
      def clear
        Thread.current[THREAD_KEY] = nil
      end

      # Get session ID from current context.
      #
      # @return [String, nil]
      def session_id
        current[:session_id]
      end

      # Get request ID from current context.
      #
      # @return [String, nil]
      def request_id
        current[:request_id]
      end

      # Get user ID from current context.
      #
      # @return [String, Integer, nil]
      def user_id
        current[:user_id]
      end

      # Get trace ID from current context.
      #
      # @return [String, nil]
      def trace_id
        current[:trace_id]
      end

      # Get span ID from current context.
      #
      # @return [String, nil]
      def span_id
        current[:span_id]
      end

      # Set trace context for distributed tracing.
      #
      # @param trace_id [String] trace identifier
      # @param span_id [String] span identifier
      # @return [Hash] the current context
      def set_trace_context(trace_id:, span_id:)
        set(trace_id: trace_id, span_id: span_id)
      end
    end
  end
end
