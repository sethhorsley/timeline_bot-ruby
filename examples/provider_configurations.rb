# frozen_string_literal: true

# Example TimelineBot configurations with provider integrations
# Choose one based on your existing observability tool

# =============================================================================
# HONEYBADGER CONFIGURATION
# =============================================================================
# If you're using Honeybadger, TimelineBot can integrate with it:

TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']

  # Enable Honeybadger integration
  config.provider = :honeybadger
  config.provider_config = {
    sync_context: true,           # Sync Honeybadger.context to TimelineBot events
    sync_user: true,              # Sync user info
    forward_to_honeybadger: false # Set to true to also send to Honeybadger
  }

  # Use similar filtering patterns as Honeybadger
  config.before_send = proc do |event|
    # Skip health checks (like Honeybadger does)
    if event[:type] == :log &&
       event.dig(:payload, :log, :source) == 'Rails::HealthController'
      false
    # Filter Wafris errors (example from your config)
    elsif event[:type] == :error &&
          event.dig(:payload, :error, :error_message)&.include?('[Wafris]')
      # Optionally create a custom event instead
      TimelineBot.track_event('wafris.blocked', {
                                message: event.dig(:payload, :error, :error_message),
                                ip: event.dig(:payload, :error, :context, :remote_ip)
                              })
      false # Don't send original error
    else
      true
    end
  end

  # Sync revision from Heroku (like your Honeybadger config)
  config.default_metadata = {
    revision: ENV['HEROKU_SLUG_COMMIT']
  }
end

# =============================================================================
# APPSIGNAL CONFIGURATION
# =============================================================================
# If you're using AppSignal, TimelineBot can integrate with it:

TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']

  # Enable AppSignal integration
  config.provider = :appsignal
  config.provider_config = {
    sync_context: true,           # Sync AppSignal transaction context
    sync_tags: true,              # Sync AppSignal tags
    forward_to_appsignal: false   # Set to true to also send to AppSignal
  }

  # Only enable in same environments as AppSignal
  config.enabled = Rails.env.production? || Rails.env.staging?

  # Use AppSignal's ignore patterns
  config.before_send = proc do |event|
    # Ignore same actions as AppSignal
    ignored_actions = ['UptimeController#healthcheck', 'Rails::HealthController#show']

    if event[:type] == :event
      event_name = event.dig(:payload, :event, :event_name)
      !ignored_actions.include?(event_name)
    else
      true
    end
  end

  # Use same app name as AppSignal
  config.default_metadata = {
    app_name: 'StateCert-web v3',
    environment: Rails.env.to_s
  }
end

# =============================================================================
# SENTRY CONFIGURATION
# =============================================================================
# If you're using Sentry, TimelineBot can integrate with it:

TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']

  # Enable Sentry integration
  config.provider = :sentry
  config.provider_config = {
    sync_context: true,           # Sync Sentry scope context
    sync_user: true,              # Sync Sentry user info
    add_breadcrumbs: true,        # Add TimelineBot events as Sentry breadcrumbs
    forward_to_sentry: false      # Set to true to also send to Sentry
  }

  # Similar to Sentry's send_default_pii
  config.before_send = proc do |_event|
    # Add user context if available
    if defined?(Sentry) && Sentry.get_current_scope&.user
      user = Sentry.get_current_scope.user
      TimelineBot.set_context(
        user_id: user[:id],
        user_email: user[:email],
        user_ip: user[:ip_address]
      )
    end
    true
  end

  # Use similar sample rates
  # Note: TimelineBot doesn't sample by default, but you can implement it:
  config.before_send = proc do |event|
    # Sample 100% of errors, 10% of logs
    if event[:type] == :error
      true
    elsif event[:type] == :log
      rand < 0.1 # 10% sample rate for logs
    else
      true
    end
  end
end

# =============================================================================
# STANDALONE CONFIGURATION (No Provider)
# =============================================================================
# If you're not using another tool, or want TimelineBot to work independently:

TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  config.enabled = Rails.env.production?

  # Custom filtering
  config.before_send = proc do |_event|
    # Your custom logic here
    true
  end

  config.default_metadata = {
    app_name: 'MyApp',
    environment: Rails.env.to_s,
    revision: ENV['HEROKU_SLUG_COMMIT']
  }
end
