# frozen_string_literal: true

# Rails generator for installing TimelineBot in a Rails application.
#
# Usage:
#   rails generate timeline_bot_install
#
class TimelineBotInstallGenerator < Rails::Generators::Base
  source_root File.expand_path('templates', __dir__)

  desc 'Creates a TimelineBot initializer and displays setup instructions'

  def copy_initializer_file
    template 'timeline_bot_initializer.rb', 'config/initializers/timeline_bot.rb'
  end

  def show_readme
    readme 'README' if behavior == :invoke
  end
end
