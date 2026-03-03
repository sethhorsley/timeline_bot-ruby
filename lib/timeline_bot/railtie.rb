# frozen_string_literal: true

require 'rails/railtie'

module TimelineBot
  # Rails integration for automatic setup and configuration.
  #
  # Automatically loads when Rails is available and sets up:
  # - Logger integration (optional)
  # - Exception tracking (optional)
  # - Request tracking middleware (optional)
  # - Graceful shutdown on app exit
  #
  class Railtie < Rails::Railtie
    # Add TimelineBot configuration to Rails config
    config.timeline_bot = ActiveSupport::OrderedOptions.new
    config.timeline_bot.enabled = true
    config.timeline_bot.auto_track_logs = true
    config.timeline_bot.auto_track_errors = true
    config.timeline_bot.auto_track_requests = true

    # Initialize TimelineBot after Rails is initialized
    initializer 'timeline_bot.configure' do |app|
      # Copy Rails config to TimelineBot configuration
      if app.config.timeline_bot.enabled
        TimelineBot.configuration.enabled = app.config.timeline_bot.enabled
        TimelineBot.configuration.auto_track_logs = app.config.timeline_bot.auto_track_logs
        TimelineBot.configuration.auto_track_errors = app.config.timeline_bot.auto_track_errors
        TimelineBot.configuration.auto_track_requests = app.config.timeline_bot.auto_track_requests
      end
    end

    # Set up automatic log tracking
    initializer 'timeline_bot.logger' do
      require_relative 'rails/log_subscriber'

      ActiveSupport::Notifications.subscribe(/.*/) do |name, start, finish, id, payload|
        next unless TimelineBot.configuration.auto_track_logs?
        next unless name.start_with?('sql.', 'render_', 'process_action.')

        TimelineBot::Rails::LogSubscriber.log_event(name, start, finish, id, payload)
      end
    end

    # Set up automatic exception tracking
    initializer 'timeline_bot.error_subscriber' do
      require_relative 'rails/exception_subscriber'

      if defined?(::Rails.error) && TimelineBot.configuration.auto_track_errors?
        ::Rails.error.subscribe(TimelineBot::Rails::ExceptionSubscriber.new)
      end
    end

    # Add middleware for request tracking
    initializer 'timeline_bot.middleware' do |app|
      require_relative 'rails/middleware'

      app.middleware.use TimelineBot::Rails::Middleware if TimelineBot.configuration.auto_track_requests?
    end

    # Graceful shutdown
    config.after_initialize do
      at_exit do
        TimelineBot.shutdown
      end
    end
  end
end
