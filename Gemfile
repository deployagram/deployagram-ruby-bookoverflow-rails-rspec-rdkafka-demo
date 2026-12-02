source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4", ">= 8.1.4.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# Kafka producer, and Avro with the Confluent Schema Registry
gem "rdkafka"
gem "avro_turf"

# Environment variables for the demo
gem "dotenv"

# Deployagram instrumentation for the service tests: the Deployagram Ruby packages, published on RubyGems.org.
gem "deployagram-rspec", "0.1.1"
gem "deployagram-kafka", "0.1.2"
gem "deployagram-webmock", "0.1.0"
gem "deployagram-core", "0.1.0"
gem "deployagram-environment", "0.1.1"
gem "deployagram-logger-client", "0.1.0"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
# gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Use Rack CORS for handling Cross-Origin Resource Sharing (CORS), making cross-origin Ajax possible
# gem "rack-cors"

group :test do
  gem "rspec"
  gem "webmock"
end

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false
end
