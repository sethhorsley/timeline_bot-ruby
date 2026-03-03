# frozen_string_literal: true

require_relative 'lib/timeline_bot/version'

Gem::Specification.new do |spec|
  spec.name = 'timeline_bot'
  spec.version = TimelineBot::VERSION
  spec.authors = ['Seth Horsley']
  spec.email = ['github.dvxhi@sl.isethi.com']

  spec.summary = 'Ruby client for TimelineBot observability platform'
  spec.description = 'Simple integration for pushing logs, errors, custom events, and session replays to TimelineBot from Ruby/Rails applications'
  spec.homepage = 'https://timelinebot.io'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.0.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = 'https://github.com/timelinebot/timeline_bot-ruby'
  spec.metadata['changelog_uri'] = 'https://github.com/timelinebot/timeline_bot-ruby/blob/main/CHANGELOG.md'

  # Post-install message
  spec.post_install_message = <<~MESSAGE

    ===============================================================================

      Thanks for installing TimelineBot! 🎉

    ===============================================================================

      For Rails applications, run the generator to create an initializer:

        rails generate timeline_bot_install

      For non-Rails applications, configure TimelineBot manually:

        TimelineBot.configure do |config|
          config.api_key = ENV['TIMELINEBOT_API_KEY']
          config.project_id = ENV['TIMELINEBOT_PROJECT_ID']
        end

      Get your API credentials from: https://app.timelinebot.io/settings/api

      Documentation: https://github.com/timelinebot/timeline_bot-ruby#readme
      Quick Start: https://github.com/timelinebot/timeline_bot-ruby/blob/main/QUICK_START.md

    ===============================================================================

  MESSAGE

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore test/ .github/])
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  # Runtime dependencies
  spec.add_dependency 'faraday', '~> 2.0'
  spec.add_dependency 'faraday-retry', '~> 2.0'

  # Development dependencies
  spec.add_development_dependency 'minitest', '~> 5.0'
  spec.add_development_dependency 'rake', '~> 13.0'
  spec.add_development_dependency 'webmock', '~> 3.0'
end
