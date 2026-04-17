source "https://rubygems.org"

ruby "3.3.0"

gem "rails", "~> 7.1.0"
gem "pg", "~> 1.5"
gem "puma", "~> 6.4"
gem "rack-cors"

# Auth
gem "devise"
gem "devise-jwt"

# Serialization
gem "blueprinter"
gem "oj"

# Background Jobs
gem "sidekiq", "~> 7.2"
gem "sidekiq-scheduler"

# Caching & Performance
gem "redis", "~> 5.0"
gem "connection_pool"

# Pagination
gem "pagy"

# Authorization
gem "pundit"

# Search & Filtering
gem "ransack"

# Notifications
gem "noticed", "~> 2.1"

# Monitoring & Error Tracking
gem "sentry-ruby"
gem "sentry-rails"

# API Documentation
gem "rswag-api"
gem "rswag-ui"

# Utilities
gem "dry-validation"
gem "dry-monads"
gem "interactor"
gem "colorize"

group :development, :test do
  gem "debug"
  gem "rspec-rails"
  gem "factory_bot_rails"
  gem "faker"
  gem "dotenv-rails"
  gem "rswag-specs"
end

group :development do
  gem "rubocop", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-performance", require: false
  gem "bullet"
  gem "annotate"
  gem "letter_opener"
  gem "brakeman", require: false
end

group :test do
  gem "shoulda-matchers"
  gem "database_cleaner-active_record"
  gem "simplecov", require: false
  gem "webmock"
  gem "vcr"
  gem "timecop"
end
