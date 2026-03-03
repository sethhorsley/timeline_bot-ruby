# frozen_string_literal: true

module TimelineBot
  # Thread-safe event buffer for batching events before sending.
  #
  # Events are queued in memory and flushed when the buffer reaches
  # the configured size or when the flush interval is reached.
  #
  class Buffer
    # Initialize a new Buffer.
    #
    # @param client [Client] TimelineBot client for sending events
    # @param config [Configuration] TimelineBot configuration
    def initialize(client, config)
      @client = client
      @config = config
      @queue = Queue.new
      @mutex = Mutex.new
    end

    # Add an event to the buffer.
    #
    # Automatically flushes if buffer size exceeds threshold.
    #
    # @param event [Hash] event hash to buffer
    # @return [void]
    def push(event)
      @queue.push(event)
      flush if size >= @config.buffer_size
    end

    # Flush all buffered events to TimelineBot.
    #
    # Thread-safe and idempotent. Multiple calls to flush will
    # not send duplicate events.
    #
    # @return [Integer] number of events flushed
    def flush
      events = []

      # Use mutex to ensure only one thread flushes at a time
      @mutex.synchronize do
        # Drain the queue
        events << @queue.pop(true) until @queue.empty?
      end

      return 0 if events.empty?

      # Send events (outside mutex to avoid blocking other threads)
      @client.send_batch(events)
      events.size
    rescue ThreadError
      # Queue is empty, nothing to flush
      0
    rescue StandardError => e
      warn "TimelineBot::Buffer: Error flushing events - #{e.class}: #{e.message}"
      0
    end

    # Get current buffer size.
    #
    # @return [Integer]
    def size
      @queue.size
    end

    # Check if buffer is empty.
    #
    # @return [Boolean]
    def empty?
      @queue.empty?
    end

    # Clear all buffered events without sending.
    #
    # @return [void]
    def clear
      @mutex.synchronize do
        @queue.clear
      end
    end
  end
end
