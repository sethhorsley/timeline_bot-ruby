# frozen_string_literal: true

module TimelineBot
  module Providers
    # AppSignal provider integration.
    #
    # Integrates TimelineBot with AppSignal for unified observability.
    # Can use AppSignal's configuration and filters.
    #
    # @example Basic usage
    #   TimelineBot.configure do |config|
    #     config.provider = :appsignal
    #     config.provider_config = {
    #       sync_context: true,
    #       sync_tags: true
    #     }
    #   end
    #
    class Appsignal < Base
      def initialize(config = {})
        super
        @sync_context = config.fetch(:sync_context, true)
        @sync_tags = config.fetch(:sync_tags, true)
        @forward_to_appsignal = config.fetch(:forward_to_appsignal, false)
      end

      def before_event(event)
        # Check if action should be ignored
        if defined?(::Appsignal) && event[:type] == :event
          event_name = event.dig(:payload, :event, :event_name)
          return false if ::Appsignal.config[:ignore_actions]&.include?(event_name)
        end

        true
      end

      def after_event(event)
        # Optionally forward to AppSignal
        return unless @forward_to_appsignal && defined?(::Appsignal)

        forward_to_appsignal(event)
      end

      def extract_context
        return {} unless defined?(::Appsignal)

        context = {}

        # Get AppSignal transaction context if available
        if ::Appsignal::Transaction.current
          transaction = ::Appsignal::Transaction.current
          context[:appsignal_transaction_id] = transaction.transaction_id if transaction.respond_to?(:transaction_id)
        end

        # Get config info
        if ::Appsignal.config
          context[:app_name] = ::Appsignal.config.name
          context[:app_revision] = ::Appsignal.config[:revision] if ::Appsignal.config[:revision]
        end

        context
      end

      def self.available?
        defined?(::Appsignal)
      end

      private

      def forward_to_appsignal(event)
        return unless ::Appsignal.active?

        case event[:type]
        when :error
          ::Appsignal.send_error(
            StandardError.new(event.dig(:payload, :error, :error_message))
          ) do |transaction|
            transaction.set_error(event.dig(:payload, :error, :error_class) || 'Error')
            transaction.set_tags(event.dig(:payload, :error, :context) || {})
          end
        end
      end
    end
  end
end
