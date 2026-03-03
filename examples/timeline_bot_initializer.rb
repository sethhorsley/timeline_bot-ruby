# frozen_string_literal: true

# Example TimelineBot initializer for Rails applications
# Copy this file to config/initializers/timeline_bot.rb

TimelineBot.configure do |config|
  # Required: Your TimelineBot API credentials
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']

  # Optional: API endpoint (defaults to https://app.timelinebot.io)
  config.api_url = ENV.fetch('TIMELINEBOT_URL', 'https://app.timelinebot.io')

  # Optional: Buffering and performance settings
  config.buffer_size = 100        # Send when this many events are buffered
  config.flush_interval = 10      # Or flush every N seconds
  config.async = true             # Use background thread for sending (recommended)

  # Optional: Control which log levels to track
  # In production, you might want to only track warnings and errors
  config.log_levels = if Rails.env.production?
                        %i[warn error fatal]
                      else
                        %i[debug info warn error fatal]
                      end

  # Optional: Master on/off switch
  # Disable in development/test to avoid sending test data
  config.enabled = Rails.env.production? || Rails.env.staging?

  # Optional: Rails auto-tracking features
  config.auto_track_logs = true       # Automatically track Rails logs
  config.auto_track_errors = true     # Automatically track Rails exceptions
  config.auto_track_requests = true   # Automatically track HTTP requests

  # Optional: Default metadata included in all events
  config.default_metadata = {
    app_name: 'MyApp',
    app_version: ENV.fetch('APP_VERSION', 'unknown'),
    environment: Rails.env.to_s,
    hostname: Socket.gethostname
  }
end

# Optional: Include TimelineBot::Tracking in your base classes
# This allows you to call track_event(...) instead of TimelineBot.track_event(...)

class ApplicationController < ActionController::Base
  include TimelineBot::Tracking

  before_action :set_timeline_context

  private

  def set_timeline_context
    TimelineBot.set_context(
      request_id: request.uuid,
      session_id: session.id,
      user_id: current_user&.id
    )
  end
end

class ApplicationJob < ActiveJob::Base
  include TimelineBot::Tracking

  before_perform do |job|
    TimelineBot.set_context(
      job_id: job.job_id,
      job_class: job.class.name,
      queue_name: job.queue_name
    )
  end
end
