ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
# Rails 6.1 needs Logger loaded before ActiveSupport with concurrent-ruby >= 1.3.5. Remove after upgrading to Rails 7.1+.
require "logger"
require "bootsnap/setup" # Speed up boot time by caching expensive operations.
