# frozen_string_literal: true

require 'test_helper'

module TimelineBot
  class TestContext < Minitest::Test
    def test_set_context
      Context.set(session_id: 'sess-123', user_id: 456)

      assert_equal 'sess-123', Context.session_id
      assert_equal 456, Context.user_id
    end

    def test_current_returns_all_context
      Context.set(session_id: 'sess-123', user_id: 456, custom: 'value')

      context = Context.current
      assert_equal 'sess-123', context[:session_id]
      assert_equal 456, context[:user_id]
      assert_equal 'value', context[:custom]
    end

    def test_current_returns_empty_hash_when_no_context
      assert_equal({}, Context.current)
    end

    def test_clear_removes_context
      Context.set(session_id: 'sess-123')
      refute_empty Context.current

      Context.clear
      assert_empty Context.current
    end

    def test_set_trace_context
      Context.set_trace_context(trace_id: 'trace-abc', span_id: 'span-xyz')

      assert_equal 'trace-abc', Context.trace_id
      assert_equal 'span-xyz', Context.span_id
    end

    def test_context_is_thread_local
      Context.set(session_id: 'main-thread')

      thread_value = nil
      thread = Thread.new do
        Context.set(session_id: 'other-thread')
        thread_value = Context.session_id
      end
      thread.join

      assert_equal 'other-thread', thread_value
      assert_equal 'main-thread', Context.session_id
    end

    def test_request_id_accessor
      Context.set(request_id: 'req-789')
      assert_equal 'req-789', Context.request_id
    end

    def test_accessors_return_nil_when_not_set
      assert_nil Context.session_id
      assert_nil Context.request_id
      assert_nil Context.user_id
      assert_nil Context.trace_id
      assert_nil Context.span_id
    end
  end
end
