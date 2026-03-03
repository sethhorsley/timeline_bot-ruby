## [Unreleased]

## [0.1.0] - 2026-03-03

### Added
- Initial release of TimelineBot Ruby client
- Core tracking API: `log`, `track_error`, `track_event`, `track_snapshot`
- Async event buffering and batching with background worker
- Thread-safe context management for correlation IDs
- Automatic Rails integration via Railtie
  - Automatic log tracking via ActiveSupport::Notifications
  - Automatic exception tracking via Rails.error
  - Automatic request tracking via Rack middleware
- `TimelineBot::Tracking` mixin module for direct method calls
- Comprehensive configuration options
- Full test coverage with Minitest
- Detailed documentation and examples
