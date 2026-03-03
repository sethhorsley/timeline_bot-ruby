# frozen_string_literal: true

require 'rails/generators/base'

module TimelineBot
  module Generators
    # Generator for installing TimelineBot in a Rails application.
    #
    # Usage:
    #   rails generate timeline_bot:install
    #
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path('templates', __dir__)

      desc 'Creates a TimelineBot initializer and displays setup instructions'

      def copy_initializer_file
        template 'timeline_bot_initializer.rb', 'config/initializers/timeline_bot.rb'
      end

      def show_readme
        readme 'README' if behavior == :invoke
      end
    end
  end
end
