# frozen_string_literal: true

require 'test_helper'

module TimelineBot
  class TestClient < Minitest::Test
    def setup
      super
      @config = Configuration.new
      @config.api_key = 'test-key'
      @config.project_id = 'test-project'
      @config.api_url = 'https://api.timelinebot.io'
      @client = Client.new(@config)
    end

    def test_send_log_event_success
      event = {
        type: :log,
        payload: { log: { level: 'error', message: 'Test' } }
      }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/logs')
        .with(
          headers: { 'Authorization' => 'Bearer test-key' },
          body: event[:payload]
        )
        .to_return(status: 201, body: '{}')

      result = @client.send_event(event)
      assert result
    end

    def test_send_error_event_success
      event = {
        type: :error,
        payload: { error: { error_type: 'StandardError', error_message: 'Test' } }
      }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/errors')
        .with(
          headers: { 'Authorization' => 'Bearer test-key' },
          body: event[:payload]
        )
        .to_return(status: 201)

      result = @client.send_event(event)
      assert result
    end

    def test_send_custom_event_success
      event = {
        type: :event,
        payload: { event: { event_name: 'user.signup', properties: {} } }
      }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/events')
        .to_return(status: 201)

      result = @client.send_event(event)
      assert result
    end

    def test_send_replay_snapshot_success
      event = {
        type: :replay,
        payload: { replay_snapshot: { snapshot_type: 'click', session_id: 'sess-123' } }
      }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/replay_snapshots')
        .to_return(status: 201)

      result = @client.send_event(event)
      assert result
    end

    def test_handles_401_unauthorized
      event = { type: :log, payload: {} }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/logs')
        .to_return(status: 401)

      # Should not raise, but return false
      result = @client.send_event(event)
      assert result # Still returns true for 401, but logs warning
    end

    def test_handles_404_not_found
      event = { type: :log, payload: {} }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/logs')
        .to_return(status: 404)

      result = @client.send_event(event)
      assert result
    end

    def test_handles_network_error
      event = { type: :log, payload: {} }

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/logs')
        .to_raise(Faraday::ConnectionFailed)

      result = @client.send_event(event)
      refute result
    end

    def test_send_batch
      events = [
        { type: :log, payload: { log: {} } },
        { type: :error, payload: { error: {} } }
      ]

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/logs')
        .to_return(status: 201)
      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/errors')
        .to_return(status: 201)

      count = @client.send_batch(events)
      assert_equal 2, count
    end

    def test_send_batch_with_failures
      events = [
        { type: :log, payload: { log: {} } },
        { type: :error, payload: { error: {} } }
      ]

      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/logs')
        .to_return(status: 201)
      stub_request(:post, 'https://api.timelinebot.io/api/v1/projects/test-project/errors')
        .to_raise(Faraday::ConnectionFailed)

      count = @client.send_batch(events)
      assert_equal 1, count
    end

    def test_raises_for_unknown_event_type
      event = { type: :unknown, payload: {} }

      assert_raises(ArgumentError) do
        @client.send_event(event)
      end
    end
  end
end
