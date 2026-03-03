# frozen_string_literal: true

require 'test_helper'

module TimelineBot
  module EventBuilders
    class TestCustomEvent < Minitest::Test
      def test_builds_basic_custom_event
        event = CustomEvent.build('user.signup', { plan: 'premium' })

        assert_equal :event, event[:type]
        assert_equal 'user.signup', event[:payload][:event][:event_name]
        assert_equal 'premium', event[:payload][:event][:properties][:plan]
        refute_nil event[:payload][:event][:occurred_at]
      end

      def test_includes_user_id
        event = CustomEvent.build('checkout.completed', {}, user_id: 123)

        assert_equal 123, event[:payload][:event][:user_id]
      end

      def test_includes_context
        Context.set(session_id: 'sess-123', user_id: 456)
        event = CustomEvent.build('page.viewed', {})

        assert_equal 'sess-123', event[:payload][:event][:session_id]
        assert_equal 456, event[:payload][:event][:user_id]
      end

      def test_merges_properties_with_metadata
        TimelineBot.configure do |config|
          config.default_metadata = { app_version: '1.0.0' }
        end

        event = CustomEvent.build('test.event', { custom: 'value' })

        assert_equal '1.0.0', event[:payload][:event][:properties][:app_version]
        assert_equal 'value', event[:payload][:event][:properties][:custom]
      end

      def test_user_id_can_be_overridden
        Context.set(user_id: 111)
        event = CustomEvent.build('test.event', {}, user_id: 222)

        assert_equal 222, event[:payload][:event][:user_id]
      end

      def test_converts_event_name_to_string
        event = CustomEvent.build(:symbol_name, {})

        assert_equal 'symbol_name', event[:payload][:event][:event_name]
        assert_kind_of String, event[:payload][:event][:event_name]
      end

      def test_empty_properties
        event = CustomEvent.build('test.event')

        assert_kind_of Hash, event[:payload][:event][:properties]
      end
    end
  end
end
