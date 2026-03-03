# frozen_string_literal: true

require 'test_helper'

module TimelineBot
  module EventBuilders
    class TestErrorEvent < Minitest::Test
      def test_builds_basic_error_event
        error = StandardError.new('Something went wrong')
        event = ErrorEvent.build(error)

        assert_equal :error, event[:type]
        assert_equal 'StandardError', event[:payload][:error][:error_type]
        assert_equal 'Something went wrong', event[:payload][:error][:error_message]
        refute_nil event[:payload][:error][:occurred_at]
        assert_equal true, event[:payload][:error][:handled]
      end

      def test_includes_stack_trace
        raise StandardError, 'Test error'
      rescue StandardError => e
        event = ErrorEvent.build(e)

        assert_kind_of Array, event[:payload][:error][:stack_trace]
        refute_empty event[:payload][:error][:stack_trace]
      end

      def test_limits_stack_trace_to_50_frames
        error = StandardError.new('Test')
        error.set_backtrace((1..100).map { |i| "line#{i}" })

        event = ErrorEvent.build(error)

        assert_equal 50, event[:payload][:error][:stack_trace].size
      end

      def test_includes_context
        error = StandardError.new('Test')
        event = ErrorEvent.build(error, context: { user_id: 123 })

        assert_equal 123, event[:payload][:error][:context][:user_id]
      end

      def test_includes_global_context
        Context.set(session_id: 'sess-123', request_id: 'req-456')
        error = StandardError.new('Test')
        event = ErrorEvent.build(error)

        assert_equal 'sess-123', event[:payload][:error][:session_id]
        assert_equal 'req-456', event[:payload][:error][:request_id]
      end

      def test_handled_flag
        error = StandardError.new('Test')

        handled_event = ErrorEvent.build(error, handled: true)
        assert_equal true, handled_event[:payload][:error][:handled]

        unhandled_event = ErrorEvent.build(error, handled: false)
        assert_equal false, unhandled_event[:payload][:error][:handled]
      end

      def test_merges_context_with_default_metadata
        TimelineBot.configure do |config|
          config.default_metadata = { app_version: '1.0.0' }
        end

        error = StandardError.new('Test')
        event = ErrorEvent.build(error, context: { custom: 'value' })

        assert_equal '1.0.0', event[:payload][:error][:context][:app_version]
        assert_equal 'value', event[:payload][:error][:context][:custom]
      end
    end
  end
end
