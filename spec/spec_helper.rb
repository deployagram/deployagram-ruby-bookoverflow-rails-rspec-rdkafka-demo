ENV["RAILS_ENV"] ||= "test"

require "dotenv"
require "rspec"
require "webmock"
WebMock.enable!
require_relative "support/book_overflow_support"

Dotenv.load(File.expand_path("../.env", __dir__))
require_relative "../config/environment"

RSpec.configure do |config|
  config.include BookOverflowSupport

  config.before(:suite) { BookOverflowSupport.start }
  config.after(:suite) { BookOverflowSupport.stop }
  config.before(:each) { BookOverflowSupport.stub_classic_books }
  config.after(:each) { WebMock.reset! }
end
