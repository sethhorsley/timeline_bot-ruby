# frozen_string_literal: true

module TimelineBot
  module Providers
    # Honeybadger provider integration.
    #
    # Integrates TimelineBot with Honeybadger for unified observability.
    # Can use Honeybadger's configuration and filters.
    #
    # @example Basic usage
    #   TimelineBot.configure do |config|
    #     config.provider = :honeybadger
    #     config.provider_config = {
    #       sync_context: true,
    #       sync_user: true
    #     }
    #   end
    #
    class Honeybadger < Base
      def initialize(config = {})
        super
        @sync_context = config.fetch(:sync_context, true)
        @sync_user = config.fetch(:sync_user, true)
        @forward_to_honeybadger = config.fetch(:forward_to_honeybadger, false)
      end

      def before_event(event)
        # Apply Honeybadger filters if configured
        if defined?(::Honeybadger) && ::Honeybadger.config.before_event
          honeybadger_event = convert_to_honeybadger_event(event)
          ::Honeybadger.config.before_event.call(honeybadger_event)
          return false if honeybadger_event.halted?
        end

        true
      end

      def after_event(event)
        # Optionally forward to Honeybadger
        return unless @forward_to_honeybadger && defined?(::Honeybadger)

        forward_to_honeybadger(event)
      end

      def extract_context
        return {} unless defined?(::Honeybadger)

        context = {}

        # Get Honeybadger context
        if ::Honeybadger.respond_to?(:context)
          hb_context = ::Honeybadger.context
          context.merge!(hb_context) if hb_context.is_a?(Hash)
        end

        # Get revision/deploy info
        context[:revision] = ::Honeybadger.config.revision if ::Honeybadger.config.respond_to?(:revision)

        context
      end

      def self.available?
        defined?(::Honeybadger)
      end

      private

      def convert_to_honeybadger_event(event)
        # Create a minimal Honeybadger-compatible event object
        OpenStruct.new(
          event_type: event[:type],
          error_message: event.dig(:payload, :log, :message) || event.dig(:payload, :error, :error_message),
          error_class: event.dig(:payload, :error, :error_type),
          context: event.dig(:payload, :log, :metadata) || event.dig(:payload, :error, :context) || {},
          halted: false
        ).tap do |e|
          def e.halt!
            @halted = true
          end

          def e.halted?
            @halted
          end
        end
      end

      def forward_to_honeybadger(event)
        case event[:type]
        when :error
          ::Honeybadger.notify(
            event.dig(:payload, :error, :error_type) || 'Error',
            error_message: event.dig(:payload, :error, :error_message),
            context: event.dig(:payload, :error, :context)
          )
        end
      end
    end
  end
end
