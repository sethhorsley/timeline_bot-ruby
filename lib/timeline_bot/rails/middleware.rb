# frozen_string_literal: true

require 'securerandom'

module TimelineBot
  module Rails
    # Rack middleware for automatic request tracking and context management.
    #
    # Automatically:
    # - Sets request context (request_id, session_id)
    # - Tracks request completion events
    # - Clears context after request
    #
    class Middleware
      def initialize(app)
        @app = app
      end

      # Process a Rack request.
      #
      # @param env [Hash] Rack environment
      # @return [Array] Rack response tuple [status, headers, body]
      def call(env)
        return @app.call(env) unless TimelineBot.configuration.enabled?

        request = ActionDispatch::Request.new(env)

        # Set request context
        setup_context(request)

        # Process request
        status, headers, body = @app.call(env)

        # Track request completion
        track_request(request, status)

        [status, headers, body]
      rescue StandardError => e
        # Ensure exception is tracked
        TimelineBot.track_error(e, context: {
                                  path: request.path,
                                  method: request.request_method
                                }, handled: false)

        raise
      ensure
        # Always clear context
        TimelineBot.clear_context
      end

      private

      def setup_context(request)
        context = {
          request_id: request.request_id || SecureRandom.uuid
        }

        # Add session ID if available
        context[:session_id] = request.session.id || SecureRandom.uuid if request.session

        # Add user ID if available (from Devise, etc.)
        if defined?(Warden) && request.env['warden']
          user = request.env['warden'].user
          context[:user_id] = user.id if user.respond_to?(:id)
        end

        TimelineBot.set_context(**context)
      end

      def track_request(request, status)
        return unless TimelineBot.configuration.auto_track_requests?

        TimelineBot.track_event('request.completed', {
          method: request.request_method,
          path: request.path,
          status: status,
          format: request.format.to_s,
          controller: request.params['controller'],
          action: request.params['action']
        }.compact)
      rescue StandardError => e
        warn "TimelineBot::Rails::Middleware: Error tracking request - #{e.class}: #{e.message}"
      end
    end
  end
end
