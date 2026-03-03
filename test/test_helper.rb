# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'timeline_bot'
require 'webmock/minitest'

require 'minitest/autorun'

# Disable real HTTP connections
WebMock.disable_net_connect!

# Reset TimelineBot configuration before each test
class Minitest::Test
  def setup
    TimelineBot.instance_variable_set(:@configuration, nil)
    TimelineBot.instance_variable_set(:@buffer, nil)
    TimelineBot.instance_variable_set(:@worker, nil)
    TimelineBot.instance_variable_set(:@client, nil)
    TimelineBot::Context.clear
  end

  def teardown
    TimelineBot::Context.clear
  end
end
