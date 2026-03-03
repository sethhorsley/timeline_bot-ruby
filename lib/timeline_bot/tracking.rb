# frozen_string_literal: true

module TimelineBot
  # Mixin module to add TimelineBot tracking methods directly to your classes.
  #
  # By including this module, you can call tracking methods without the
  # TimelineBot prefix.
  #
  # @example In a Rails controller
  #   class ApplicationController < ActionController::Base
  #     include TimelineBot::Tracking
  #
  #     def create
  #       # Now you can call track_event directly
  #       track_event("user.signup", {plan: "premium"})
  #     end
  #   end
  #
  # @example In a service object
  #   class PaymentService
  #     include TimelineBot::Tracking
  #
  #     def process_payment(order)
  #       track_event("payment.started", {order_id: order.id})
  #       # ... process payment ...
  #       track_event("payment.completed", {order_id: order.id, amount: order.total})
  #     rescue => e
  #       track_error(e, context: {order_id: order.id})
  #       raise
  #     end
  #   end
  #
  module Tracking
    # Log a message to TimelineBot.
    #
    # @param level [Symbol, String] log level
    # @param message [String] log message
    # @param options [Hash] optional source, metadata, and correlation IDs
    # @return [void]
    # @see TimelineBot.log
    def log(level, message, **options)
      TimelineBot.log(level, message, **options)
    end

    # Track an exception/error to TimelineBot.
    #
    # @param exception [Exception] the exception to track
    # @param options [Hash] optional context, handled flag, and correlation IDs
    # @return [void]
    # @see TimelineBot.track_error
    def track_error(exception, **options)
      TimelineBot.track_error(exception, **options)
    end

    # Track a custom event to TimelineBot.
    #
    # @param name [String] event name
    # @param properties [Hash] event properties
    # @param options [Hash] optional user_id, correlation IDs, and other options
    # @return [void]
    # @see TimelineBot.track_event
    def track_event(name, properties = {}, **options)
      TimelineBot.track_event(name, properties, **options)
    end

    # Track a session replay snapshot to TimelineBot.
    #
    # @param type [Symbol, String] snapshot type
    # @param session_id [String] session identifier
    # @param payload [Hash] snapshot payload
    # @param options [Hash] optional correlation IDs and other options
    # @return [void]
    # @see TimelineBot.track_snapshot
    def track_snapshot(type, session_id, payload = {}, **options)
      TimelineBot.track_snapshot(type, session_id, payload, **options)
    end

    # Set context for TimelineBot tracking.
    #
    # @param context [Hash] context hash
    # @return [void]
    # @see TimelineBot.set_context
    def set_timeline_context(**context)
      TimelineBot.set_context(**context)
    end

    # Clear TimelineBot context.
    #
    # @return [void]
    # @see TimelineBot.clear_context
    def clear_timeline_context
      TimelineBot.clear_context
    end
  end
end
