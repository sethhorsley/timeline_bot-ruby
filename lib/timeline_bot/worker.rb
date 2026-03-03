# frozen_string_literal: true

module TimelineBot
  # Background worker thread for periodic buffer flushing.
  #
  # Runs in a separate thread and flushes the buffer at regular
  # intervals to ensure events are sent even if the buffer doesn't
  # fill up.
  #
  class Worker
    # @return [Boolean] whether the worker is running
    attr_reader :running

    # Initialize a new Worker.
    #
    # @param buffer [Buffer] event buffer to flush
    # @param config [Configuration] TimelineBot configuration
    def initialize(buffer, config)
      @buffer = buffer
      @config = config
      @running = false
      @thread = nil
    end

    # Start the worker thread.
    #
    # Creates a new background thread that periodically flushes
    # the buffer based on the configured flush_interval.
    #
    # @return [self]
    def start
      return self if @running

      @running = true
      @thread = Thread.new do
        Thread.current.name = 'timeline_bot_worker'
        Thread.current.abort_on_exception = false

        loop do
          break unless @running

          sleep @config.flush_interval

          begin
            @buffer.flush if @running
          rescue StandardError => e
            warn "TimelineBot::Worker: Error in flush loop - #{e.class}: #{e.message}"
          end
        end
      end

      self
    end

    # Stop the worker thread and perform final flush.
    #
    # Gracefully stops the worker thread and flushes any
    # remaining buffered events.
    #
    # @return [void]
    def stop
      return unless @running

      @running = false

      # Wait for thread to finish (with timeout)
      @thread&.join(5)

      # Kill thread if still running
      @thread&.kill if @thread&.alive?

      # Final flush of any remaining events
      @buffer.flush
    end

    # Check if worker is running.
    #
    # @return [Boolean]
    def running?
      @running && @thread&.alive?
    end
  end
end
