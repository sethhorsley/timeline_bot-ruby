# frozen_string_literal: true

module TimelineBot
  module Providers
    # Base provider interface for integrating with observability tools.
    #
    # Providers allow TimelineBot to work alongside existing tools like
    # Honeybadger, AppSignal, or Sentry, or use their configuration.
    #
    class Base
      attr_reader :config

      def initialize(config = {})
        @config = config
      end

      # Called before an event is sent to TimelineBot.
      # Return false to halt the event.
      #
      # @param event [Hash] the event to be sent
      # @return [Boolean] true to continue, false to halt
      def before_event(_event)
        true
      end

      # Called after an event is successfully sent.
      #
      # @param event [Hash] the event that was sent
      # @return [void]
      def after_event(event)
        # Override in subclass
      end

      # Extract context from the provider's configuration.
      #
      # @return [Hash] context to include in events
      def extract_context
        {}
      end

      # Check if the provider gem is available.
      #
      # @return [Boolean]
      def self.available?
        false
      end
    end
  end
end
