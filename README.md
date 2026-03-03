# TimelineBot Ruby Client

[![Gem Version](https://badge.fury.io/rb/timeline_bot.svg)](https://badge.fury.io/rb/timeline_bot)

The official Ruby client for [TimelineBot](https://timelinebot.io) - a powerful observability platform for tracking logs, errors, custom events, and session replays from your Ruby/Rails applications.

## Features

- **Simple Configuration**: Single-line setup with API key and project ID
- **Automatic Rails Integration**: Zero-code integration for logs, errors, and requests
- **Async & Performant**: Buffered and batched event sending with background workers
- **Context Tracking**: Automatic session, request, and trace correlation
- **Flexible API**: Use module-level methods or include tracking methods directly in your classes
- **Thread-Safe**: Built for concurrent environments

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'timeline_bot'
```

And then execute:

```bash
bundle install
```

## Quick Start

### Rails Setup (Recommended)

Run the generator to create an initializer:

```bash
rails generate timeline_bot_install
```

This will create `config/initializers/timeline_bot.rb` with a complete configuration template and display setup instructions.

### Manual Configuration

Alternatively, create an initializer file manually at `config/initializers/timeline_bot.rb`:

```ruby
TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  config.api_url = ENV.fetch('TIMELINEBOT_URL', 'https://app.timelinebot.io')
  
  # Optional: Buffering settings
  config.buffer_size = 100      # Send when 100 events buffered
  config.flush_interval = 10    # Or flush every 10 seconds
  config.async = true           # Use background thread (default: true)
  
  # Optional: Filtering
  config.log_levels = [:warn, :error, :fatal]  # Only send these log levels
  config.enabled = true         # Master on/off switch
end
```

### Rails Configuration

For Rails applications, you can also configure auto-tracking in your environment files:

```ruby
# config/environments/production.rb
config.timeline_bot.enabled = true
config.timeline_bot.auto_track_logs = true
config.timeline_bot.auto_track_errors = true
config.timeline_bot.auto_track_requests = true
```

## Usage

### 1. Manual Logging

```ruby
# Log messages with different levels
TimelineBot.log(:info, "User signed in", source: "AuthService", metadata: {user_id: 123})
TimelineBot.log(:error, "Payment failed", source: "PaymentService", metadata: {order_id: 456})
TimelineBot.log(:warn, "Slow database query", source: "ActiveRecord", metadata: {duration: 5200})
```

### 2. Error Tracking

```ruby
# Track exceptions manually
begin
  risky_operation
rescue => e
  TimelineBot.track_error(e, context: {user_id: current_user.id, order_id: order.id})
  raise
end

# In Rails, exceptions are automatically tracked when auto_track_errors is enabled
```

### 3. Custom Events

```ruby
# Track custom analytics events
TimelineBot.track_event("user.signup", {
  user_id: user.id,
  plan: "premium",
  trial: true,
  referrer: "google"
})

TimelineBot.track_event("checkout.completed", {
  order_id: order.id,
  total: 99.99,
  items: 3,
  currency: "USD"
})

TimelineBot.track_event("feature.used", {
  feature_name: "export_csv",
  user_id: current_user.id
})
```

### 4. Session Replay Tracking

```ruby
# Track user interactions (usually from frontend, but can be server-side)
TimelineBot.track_snapshot(:click, session.id, {
  target: "button#submit",
  x: 100,
  y: 200,
  timestamp: Time.now.to_i
})

TimelineBot.track_snapshot(:navigation, session.id, {
  from: "/products",
  to: "/checkout",
  method: "click"
})
```

### 5. Using the Tracking Module (Direct Method Calls)

Include the `TimelineBot::Tracking` module in your classes to call tracking methods without the `TimelineBot.` prefix:

```ruby
# In a Rails controller
class ApplicationController < ActionController::Base
  include TimelineBot::Tracking

  def create
    # Now you can call track_event directly!
    track_event("user.signup", {plan: params[:plan]})
    
    # Or track errors
    track_error(exception, context: {user_id: current_user.id})
  end
end

# In a service object
class PaymentService
  include TimelineBot::Tracking

  def process_payment(order)
    track_event("payment.started", {order_id: order.id})
    
    # ... process payment ...
    
    track_event("payment.completed", {
      order_id: order.id,
      amount: order.total
    })
  rescue => e
    track_error(e, context: {order_id: order.id})
    raise
  end
end

# In a background job
class DataExportJob < ApplicationJob
  include TimelineBot::Tracking
  
  def perform(user_id)
    track_event("export.started", {user_id: user_id})
    
    # ... export data ...
    
    track_event("export.completed", {user_id: user_id, records: count})
  end
end
```

### 6. Context Management

Set context once per request/thread and it will be automatically included in all events:

```ruby
# Set context for the current thread
TimelineBot.set_context(
  session_id: SecureRandom.uuid,
  request_id: request.uuid,
  user_id: current_user.id,
  tenant_id: current_tenant.id
)

# All subsequent events in this thread will include this context
TimelineBot.log(:info, "Processing checkout")  # Includes session_id, request_id, user_id, tenant_id
TimelineBot.track_event("checkout.completed")  # Includes session_id, request_id, user_id, tenant_id

# Clear context when done (automatically done by Rails middleware)
TimelineBot.clear_context
```

### 7. Distributed Tracing

Integrate with OpenTelemetry or other tracing systems:

```ruby
# Set trace context from OpenTelemetry
TimelineBot.set_context(
  trace_id: OpenTelemetry.current_span.context.trace_id,
  span_id: OpenTelemetry.current_span.context.span_id
)

# Or use the helper method
TimelineBot::Context.set_trace_context(
  trace_id: trace_id,
  span_id: span_id
)
```

## Rails Integration

### Automatic Logger Integration

When `auto_track_logs` is enabled, TimelineBot automatically captures:
- SQL queries with execution time
- View renders with duration
- Controller actions with status codes
- All Rails log messages matching configured log levels

### Automatic Exception Tracking

When `auto_track_errors` is enabled, TimelineBot automatically captures:
- All unhandled exceptions in your Rails app
- Exceptions reported via `Rails.error.report`
- Stack traces, error context, and correlation IDs

### Rack Middleware

When `auto_track_requests` is enabled, the middleware:
- Sets request context (request_id, session_id, user_id)
- Tracks request completion events
- Automatically clears context after each request
- Works with Devise, Warden, and other authentication systems

## Provider Integration

TimelineBot can integrate with existing observability tools like Honeybadger, AppSignal, or Sentry. This allows you to:

- Sync context and user information between tools
- Apply the same filters and before-send hooks
- Optionally forward events to both TimelineBot and your existing tool
- Use similar configuration patterns

### Honeybadger Integration

```ruby
TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  
  # Enable Honeybadger integration
  config.provider = :honeybadger
  config.provider_config = {
    sync_context: true,           # Sync Honeybadger.context
    sync_user: true,              # Sync user info
    forward_to_honeybadger: false # Also send to Honeybadger
  }
  
  # Use Honeybadger-style filtering
  config.before_send = proc do |event|
    if event[:type] == :error && 
       event.dig(:payload, :error, :error_message)&.include?('[Wafris]')
      false # Skip this event
    else
      true
    end
  end
  
  config.default_metadata = {
    revision: ENV['HEROKU_SLUG_COMMIT']
  }
end
```

### AppSignal Integration

```ruby
TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  
  # Enable AppSignal integration
  config.provider = :appsignal
  config.provider_config = {
    sync_context: true,         # Sync AppSignal transaction context
    sync_tags: true,            # Sync tags
    forward_to_appsignal: false # Also send to AppSignal
  }
  
  config.enabled = Rails.env.production? || Rails.env.staging?
  
  config.default_metadata = {
    app_name: 'MyApp',
    environment: Rails.env.to_s
  }
end
```

### Sentry Integration

```ruby
TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  
  # Enable Sentry integration
  config.provider = :sentry
  config.provider_config = {
    sync_context: true,      # Sync Sentry scope context
    sync_user: true,         # Sync user info
    add_breadcrumbs: true,   # Add TimelineBot events as breadcrumbs
    forward_to_sentry: false # Also send to Sentry
  }
  
  # Sync user context from Sentry
  config.before_send = proc do |event|
    if defined?(Sentry) && Sentry.get_current_scope&.user
      user = Sentry.get_current_scope.user
      TimelineBot.set_context(
        user_id: user[:id],
        user_email: user[:email]
      )
    end
    true
  end
end
```

## Configuration Options

### Core Configuration

```ruby
TimelineBot.configure do |config|
  # Required
  config.api_key = 'your-api-key'           # TimelineBot API key
  config.project_id = 'your-project-id'     # TimelineBot project ID
  
  # Optional
  config.api_url = 'https://app.timelinebot.io'  # API endpoint
  config.enabled = true                     # Enable/disable TimelineBot
  config.async = true                       # Send events asynchronously
  config.buffer_size = 100                  # Events to buffer before sending
  config.flush_interval = 10                # Seconds between buffer flushes
  
  # Filtering
  config.log_levels = [:debug, :info, :warn, :error, :fatal]  # Log levels to track
  
  # Rails-specific (when using Rails)
  config.auto_track_logs = true             # Auto-track Rails logs
  config.auto_track_errors = true           # Auto-track Rails errors
  config.auto_track_requests = true         # Auto-track Rails requests
  
  # Default metadata included in all events
  config.default_metadata = {
    app_version: '1.0.0',
    environment: Rails.env
  }
end
```

### Environment-Specific Configuration

```ruby
# config/environments/production.rb
config.timeline_bot.enabled = true
config.timeline_bot.log_levels = [:warn, :error, :fatal]

# config/environments/development.rb
config.timeline_bot.enabled = false

# config/environments/test.rb
config.timeline_bot.enabled = false
```

## API Reference

### TimelineBot Module Methods

```ruby
# Configuration
TimelineBot.configure { |config| ... }
TimelineBot.configuration

# Logging
TimelineBot.log(level, message, source: nil, metadata: {}, **options)

# Error tracking
TimelineBot.track_error(exception, context: {}, handled: true, **options)

# Custom events
TimelineBot.track_event(name, properties = {}, **options)

# Session replay
TimelineBot.track_snapshot(type, session_id, payload = {}, **options)

# Context management
TimelineBot.set_context(**context)
TimelineBot.clear_context

# Lifecycle
TimelineBot.flush          # Flush buffered events immediately
TimelineBot.shutdown       # Shutdown worker and flush remaining events
```

### TimelineBot::Tracking Mixin Methods

When you `include TimelineBot::Tracking`, you get access to:

```ruby
log(level, message, **options)
track_error(exception, **options)
track_event(name, properties = {}, **options)
track_snapshot(type, session_id, payload = {}, **options)
set_timeline_context(**context)
clear_timeline_context
```

## Best Practices

### 1. Use Context Management

Set context at the beginning of each request/job to automatically correlate all events:

```ruby
class ApplicationController < ActionController::Base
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
```

### 2. Include Tracking Module in Base Classes

```ruby
class ApplicationController < ActionController::Base
  include TimelineBot::Tracking
end

class ApplicationJob < ActiveJob::Base
  include TimelineBot::Tracking
end
```

### 3. Use Descriptive Event Names

Use namespaced event names with dot notation:

```ruby
# Good
track_event("user.signup", ...)
track_event("checkout.completed", ...)
track_event("subscription.canceled", ...)

# Avoid
track_event("signup", ...)
track_event("checkout", ...)
```

### 4. Add Relevant Context

Include meaningful metadata that helps with debugging:

```ruby
track_event("payment.failed", {
  order_id: order.id,
  amount: order.total,
  payment_method: "stripe",
  error_code: "card_declined",
  user_id: current_user.id
})
```

### 5. Graceful Shutdown

Ensure buffered events are sent before application shutdown:

```ruby
# In Rails, this is automatic via the Railtie
# For non-Rails apps, add this to your shutdown process:
at_exit do
  TimelineBot.shutdown
end
```

## Performance Considerations

- **Async Mode**: Events are buffered in memory and sent in batches via background thread
- **Minimal Overhead**: Typical overhead is <1ms per event when using async mode
- **Automatic Retries**: Failed requests are retried with exponential backoff
- **Thread-Safe**: All operations are thread-safe for concurrent environments

## Troubleshooting

### Events Not Appearing in TimelineBot

1. Check that TimelineBot is enabled:
   ```ruby
   TimelineBot.configuration.enabled?  # Should return true
   ```

2. Verify your API credentials are correct

3. Check for error messages in your logs

4. Ensure events are being flushed:
   ```ruby
   TimelineBot.flush
   ```

### High Memory Usage

If buffering too many events:

```ruby
config.buffer_size = 50        # Reduce buffer size
config.flush_interval = 5      # Flush more frequently
```

### Slow Performance

If synchronous mode is slowing down requests:

```ruby
config.async = true  # Enable async mode (default)
```

## Development

After checking out the repo, run:

```bash
bundle install
bundle exec rake test
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/timelinebot/timeline_bot-ruby.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Support

- Documentation: https://timelinebot.io/docs
- Email: support@timelinebot.io
- Issues: https://github.com/timelinebot/timeline_bot-ruby/issues
