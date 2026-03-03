# frozen_string_literal: true

module TimelineBot
  module Providers
    # Sentry provider integration.
    #
    # Integrates TimelineBot with Sentry for unified observability.
    # Can use Sentry's configuration, breadcrumbs, and context.
    #
    # @example Basic usage
    #   TimelineBot.configure do |config|
    #     config.provider = :sentry
    #     config.provider_config = {
    #       sync_context: true,
    #       sync_user: true,
    #       add_breadcrumbs: true
    #     }
    #   end
    #
    class Sentry < Base
      def initialize(config = {})
        super
        @sync_context = config.fetch(:sync_context, true)
        @sync_user = config.fetch(:sync_user, true)
        @add_breadcrumbs = config.fetch(:add_breadcrumbs, true)
        @forward_to_sentry = config.fetch(:forward_to_sentry, false)
      end

      def before_event(event)
        # Apply Sentry before_send if configured
        if defined?(::Sentry) && ::Sentry.configuration.before_send
          sentry_event = convert_to_sentry_event(event)
          result = ::Sentry.configuration.before_send.call(sentry_event, nil)
          return false if result.nil?
        end

        # Add breadcrumb to Sentry
        add_breadcrumb(event) if @add_breadcrumbs && defined?(::Sentry)

        true
      end

      def after_event(event)
        # Optionally forward to Sentry
        return unless @forward_to_sentry && defined?(::Sentry)

        forward_to_sentry(event)
      end

      def extract_context
        return {} unless defined?(::Sentry)

        context = {}

        # Get Sentry scope context
        ::Sentry.get_current_scope&.tap do |scope|
          context.merge!(scope.contexts) if scope.respond_to?(:contexts)
          context[:sentry_user] = scope.user if scope.respond_to?(:user) && @sync_user
          context[:sentry_tags] = scope.tags if scope.respond_to?(:tags)
        end

        # Get DSN info
        context[:sentry_environment] = ::Sentry.configuration.environment if ::Sentry.configuration.dsn

        context
      end

      def self.available?
        defined?(::Sentry)
      end

      private

      def convert_to_sentry_event(event)
        # Create a minimal Sentry-compatible event
        {
          level: event_level(event),
          message: event_message(event),
          extra: event.dig(:payload) || {}
        }
      end

      def event_level(event)
        case event[:type]
        when :error then :error
        when :log
          level = event.dig(:payload, :log, :level)
          case level
          when 'fatal' then :fatal
          when 'error' then :error
          when 'warn' then :warning
          when 'info' then :info
          else :debug
          end
        else :info
        end
      end

      def event_message(event)
        case event[:type]
        when :log
          event.dig(:payload, :log, :message)
        when :error
          event.dig(:payload, :error, :error_message)
        when :event
          event.dig(:payload, :event, :event_name)
        else
          'TimelineBot Event'
        end
      end

      def add_breadcrumb(event)
        ::Sentry.add_breadcrumb(
          ::Sentry::Breadcrumb.new(
            category: "timeline_bot.#{event[:type]}",
            message: event_message(event),
            level: event_level(event),
            data: event[:payload]
          )
        )
      end

      def forward_to_sentry(event)
        case event[:type]
        when :error
          ::Sentry.capture_message(
            event.dig(:payload, :error, :error_message),
            level: :error,
            extra: event.dig(:payload, :error, :context)
          )
        end
      end
    end
  end
end
