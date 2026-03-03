# Quick Start Guide

Get up and running with TimelineBot in under 5 minutes!

## 1. Installation

Add to your Gemfile:

```ruby
gem 'timeline_bot'
```

Then run:

```bash
bundle install
```

## 2. Configuration (Rails)

Run the generator to create the initializer:

```bash
rails generate timeline_bot_install
```

This creates `config/initializers/timeline_bot.rb` with the following content:

```ruby
TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  config.enabled = Rails.env.production?
end
```

Set your environment variables:

```bash
export TIMELINEBOT_API_KEY="your-api-key"
export TIMELINEBOT_PROJECT_ID="your-project-id"
```

That's it! Your Rails app is now automatically tracking:
- ✅ All logs (warn, error, fatal)
- ✅ All exceptions
- ✅ All HTTP requests

## 3. Track Custom Events

### Option A: Using TimelineBot directly

```ruby
TimelineBot.track_event("user.signup", {
  user_id: user.id,
  plan: "premium"
})
```

### Option B: Include the Tracking module (recommended)

```ruby
class ApplicationController < ActionController::Base
  include TimelineBot::Tracking
  
  def create
    # Now you can call track_event directly!
    track_event("user.signup", {
      user_id: user.id,
      plan: params[:plan]
    })
  end
end
```

## 4. Manual Error Tracking

```ruby
begin
  risky_operation
rescue => e
  TimelineBot.track_error(e, context: {
    user_id: current_user.id,
    action: "checkout"
  })
  raise
end
```

## 5. Set Context (Optional but Recommended)

Add to your ApplicationController:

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

Now all events will automatically include request_id, session_id, and user_id!

## 6. View Your Events

Log in to your TimelineBot dashboard at [https://app.timelinebot.io](https://app.timelinebot.io) to see your events in real-time.

## Common Use Cases

### Track Feature Usage

```ruby
class ExportController < ApplicationController
  include TimelineBot::Tracking
  
  def create
    track_event("export.started", {
      format: params[:format],
      record_count: records.count
    })
    
    # ... perform export ...
    
    track_event("export.completed", {
      format: params[:format],
      record_count: records.count,
      file_size: file.size
    })
  end
end
```

### Track Background Jobs

```ruby
class DataProcessingJob < ApplicationJob
  include TimelineBot::Tracking
  
  def perform(user_id)
    track_event("data.processing.started", {user_id: user_id})
    
    # ... process data ...
    
    track_event("data.processing.completed", {
      user_id: user_id,
      records_processed: count
    })
  end
end
```

### Track Business Metrics

```ruby
class OrdersController < ApplicationController
  include TimelineBot::Tracking
  
  def create
    @order = Order.create!(order_params)
    
    track_event("order.created", {
      order_id: @order.id,
      total: @order.total,
      items_count: @order.items.count,
      payment_method: params[:payment_method]
    })
    
    # ... rest of the action ...
  end
end
```

## Configuration for Different Environments

```ruby
# config/initializers/timeline_bot.rb
TimelineBot.configure do |config|
  config.api_key = ENV['TIMELINEBOT_API_KEY']
  config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
  
  # Only enable in production and staging
  config.enabled = Rails.env.production? || Rails.env.staging?
  
  # In production, only track warnings and errors
  # In staging, track everything for debugging
  config.log_levels = if Rails.env.production?
                        [:warn, :error, :fatal]
                      else
                        [:debug, :info, :warn, :error, :fatal]
                      end
end
```

## Next Steps

- Read the full [README](README.md) for detailed documentation
- Check out [examples/timeline_bot_initializer.rb](examples/timeline_bot_initializer.rb) for a complete configuration example
- Visit [https://timelinebot.io/docs](https://timelinebot.io/docs) for more guides and tutorials

## Need Help?

- Email: support@timelinebot.io
- Issues: https://github.com/timelinebot/timeline_bot-ruby/issues
