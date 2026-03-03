# frozen_string_literal: true

require 'test_helper'

module TimelineBot
  module EventBuilders
    class TestLogEvent < Minitest::Test
      def test_builds_basic_log_event
        event = LogEvent.build(:error, 'Database connection failed')

        assert_equal :log, event[:type]
        assert_equal 'error', event[:payload][:log][:level]
        assert_equal 'Database connection failed', event[:payload][:log][:message]
        refute_nil event[:payload][:log][:occurred_at]
      end

      def test_includes_source
        event = LogEvent.build(:info, 'Test message', source: 'TestService')

        assert_equal 'TestService', event[:payload][:log][:source]
      end

      def test_includes_metadata
        event = LogEvent.build(:warn, 'Slow query', metadata: { query_time: 5.2 })

        assert_equal 5.2, event[:payload][:log][:metadata][:query_time]
      end

      def test_includes_context
        Context.set(session_id: 'sess-123', request_id: 'req-456')
        event = LogEvent.build(:info, 'Test')

        assert_equal 'sess-123', event[:payload][:log][:session_id]
        assert_equal 'req-456', event[:payload][:log][:request_id]
      end

      def test_merges_default_metadata
        TimelineBot.configure do |config|
          config.default_metadata = { app_version: '1.0.0' }
        end

        event = LogEvent.build(:info, 'Test', metadata: { custom: 'value' })

        assert_equal '1.0.0', event[:payload][:log][:metadata][:app_version]
        assert_equal 'value', event[:payload][:log][:metadata][:custom]
      end

      def test_correlation_ids_can_be_overridden
        Context.set(session_id: 'context-session')
        event = LogEvent.build(:info, 'Test', session_id: 'override-session')

        assert_equal 'override-session', event[:payload][:log][:session_id]
      end

      def test_converts_level_to_string
        event = LogEvent.build(:error, 'Test')

        assert_equal 'error', event[:payload][:log][:level]
        assert_kind_of String, event[:payload][:log][:level]
      end
    end
  end
end
