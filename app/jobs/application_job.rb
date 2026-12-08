class ApplicationJob < ActiveJob::Base
  # Retry transient SQLite lock/deadlock errors under Solid Queue concurrency
  retry_on ActiveRecord::Deadlocked, wait: :polynomially_longer, attempts: 5
  retry_on SQLite3::BusyException, wait: 1.second, attempts: 5 if defined?(SQLite3::BusyException)

  # Discard jobs whose underlying records were deleted before execution
  discard_on ActiveJob::DeserializationError
end
