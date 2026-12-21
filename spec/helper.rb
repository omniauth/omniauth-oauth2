$LOAD_PATH.unshift File.expand_path("..", __FILE__)
$LOAD_PATH.unshift File.expand_path("../../lib", __FILE__)

# Coverage is measured on CRuby 3.3+ only. SimpleCov 1.3 needs Ruby 3.3,
# and JRuby and TruffleRuby count lines differently. Mutant runs the specs
# against mutated code, so coverage is skipped there too.
if RUBY_ENGINE == "ruby" && Gem::Version.new(RUBY_VERSION) >= Gem::Version.new("3.3") && !defined?(Mutant)
  require "simplecov"
  require "simplecov-lcov"

  SimpleCov::Formatter::LcovFormatter.config.report_with_single_file = true

  SimpleCov.formatters = [
    SimpleCov::Formatter::HTMLFormatter,
    SimpleCov::Formatter::LcovFormatter,
  ]

  SimpleCov.start "strict"
end

require "rspec"
require "rack/test"
require "webmock/rspec"
require "omniauth"
require "omniauth-oauth2"

# Reads the sign-ins OmniAuth remembers in the session, by state, oldest
# first. OmniAuth 2.4.4 stores them as an array of [state, sign-in] pairs,
# and earlier versions as a hash, so specs read them through this to pass
# with either.
module SignInsHelper
  def remembered_sign_ins(session)
    session.fetch("omniauth.sign_ins").to_h
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
  config.extend OmniAuth::Test::StrategyMacros, :type => :strategy
  config.include Rack::Test::Methods
  config.include WebMock::API
  config.include SignInsHelper
end

OmniAuth.config.logger = Logger.new(File::NULL)
