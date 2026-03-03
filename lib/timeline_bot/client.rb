# frozen_string_literal: true

require 'faraday'
require 'faraday/retry'

module TimelineBot
  # HTTP client for sending events to TimelineBot API.
  #
  # Handles authentication, request formatting, error handling,
  # and retries for the TimelineBot API.
  #
  class Client
    # @return [Configuration] the TimelineBot configuration
    attr_reader :config

    # Initialize a new Client.
    #
    # @param config [Configuration] TimelineBot configuration
    def initialize(config)
      @config = config
      @connection = build_connection
    end

    # Send a single event to TimelineBot.
    #
    # @param event [Hash] event hash with :type and :payload keys
    # @return [Boolean] true if successful
    def send_event(event)
      endpoint = event_endpoint(event[:type])
      response = @connection.post(endpoint) do |req|
        req.headers['Authorization'] = "Bearer #{config.api_key}"
        req.headers['Content-Type'] = 'application/json'
        req.body = event[:payload]
      end

      handle_response(response)
      true
    rescue Faraday::Error => e
      handle_error(e, event)
      false
    end

    # Send multiple events in batch (sends individually for now).
    #
    # @param events [Array<Hash>] array of event hashes
    # @return [Integer] number of successfully sent events
    def send_batch(events)
      success_count = 0
      events.each do |event|
        success_count += 1 if send_event(event)
      end
      success_count
    end

    private

    def build_connection
      Faraday.new(url: config.api_url) do |f|
        f.request :json
        f.request :retry, max: 3, interval: 0.5, backoff_factor: 2
        f.response :json, content_type: /\bjson$/
        f.adapter Faraday.default_adapter
      end
    end

    def event_endpoint(type)
      case type
      when :log
        "/api/v1/projects/#{config.project_id}/logs"
      when :error
        "/api/v1/projects/#{config.project_id}/errors"
      when :event
        "/api/v1/projects/#{config.project_id}/events"
      when :replay
        "/api/v1/projects/#{config.project_id}/replay_snapshots"
      else
        raise ArgumentError, "Unknown event type: #{type}"
      end
    end

    def handle_response(response)
      case response.status
      when 200, 201
        # Success
      when 401
        warn_user 'TimelineBot: Unauthorized - check your API key'
      when 404
        warn_user 'TimelineBot: Project not found - check your project_id'
      when 422
        warn_user "TimelineBot: Validation error - #{response.body}"
      when 429
        warn_user 'TimelineBot: Rate limit exceeded - backing off'
      else
        warn_user "TimelineBot: Unexpected response #{response.status}"
      end
    end

    def handle_error(error, event)
      warn_user "TimelineBot: Failed to send #{event[:type]} event - #{error.class}: #{error.message}"
    end

    def warn_user(message)
      warn message if defined?(Rails)
      warn message unless defined?(Rails)
    end
  end
end
