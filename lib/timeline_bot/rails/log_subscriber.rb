# frozen_string_literal: true

module TimelineBot
  module Rails
    # Subscribes to Rails ActiveSupport::Notifications for automatic log tracking.
    #
    # Captures important Rails events like SQL queries, view renders,
    # and controller actions.
    #
    class LogSubscriber
      # Log a Rails notification event.
      #
      # @param name [String] event name (e.g., "sql.active_record")
      # @param start [Time] event start time
      # @param finish [Time] event finish time
      # @param id [String] unique event ID
      # @param payload [Hash] event payload
      # @return [void]
      def self.log_event(name, start, finish, _id, payload)
        return unless TimelineBot.configuration.enabled?

        duration = (finish - start) * 1000 # Convert to milliseconds
        level = determine_level(name, payload, duration)

        return unless TimelineBot.configuration.track_log_level?(level)

        message = build_message(name, payload, duration)
        metadata = build_metadata(name, payload, duration)

        TimelineBot.log(level, message, source: 'Rails', metadata: metadata)
      rescue StandardError => e
        warn "TimelineBot::Rails::LogSubscriber: Error logging event - #{e.class}: #{e.message}"
      end

      private_class_method def self.determine_level(_name, payload, duration)
        # Check for errors
        return :error if payload[:exception] || payload[:exception_object]

        # Check for slow queries/renders
        return :warn if duration > 1000 # 1 second

        # Default to info
        :info
      end

      private_class_method def self.build_message(name, payload, duration)
        case name
        when /^sql\./
          "SQL Query (#{duration.round(2)}ms): #{payload[:sql]&.truncate(200)}"
        when /^render_/
          "Rendered #{payload[:identifier]} (#{duration.round(2)}ms)"
        when 'process_action.action_controller'
          "#{payload[:controller]}##{payload[:action]} (#{payload[:status]})"
        else
          "#{name} (#{duration.round(2)}ms)"
        end
      end

      private_class_method def self.build_metadata(name, payload, duration)
        metadata = {
          event_name: name,
          duration_ms: duration.round(2)
        }

        # Add SQL-specific metadata
        if name.start_with?('sql.')
          metadata[:sql] = payload[:sql]
          metadata[:database] = payload[:name]
        end

        # Add controller-specific metadata
        if name == 'process_action.action_controller'
          metadata[:controller] = payload[:controller]
          metadata[:action] = payload[:action]
          metadata[:format] = payload[:format]
          metadata[:method] = payload[:method]
          metadata[:path] = payload[:path]
          metadata[:status] = payload[:status]
          metadata[:view_runtime] = payload[:view_runtime]
          metadata[:db_runtime] = payload[:db_runtime]
        end

        # Add exception metadata if present
        if payload[:exception]
          metadata[:exception_class] = payload[:exception][0]
          metadata[:exception_message] = payload[:exception][1]
        end

        metadata.compact
      end
    end
  end
end
