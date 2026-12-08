require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module DesisagaRails
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[ assets tasks ])

    # Align Date.current / Time.current with Indian festival calendar & Blazer ("Mumbai")
    config.time_zone = "Asia/Kolkata"

    # Route 404 responses cleanly through ErrorsController instead of a catch-all auth-gated route
    config.exceptions_app = self.routes

    # ActiveStorage variants are unused; disable processor so image_processing/libvips stay omitted cleanly
    config.active_storage.variant_processor = :disabled
  end
end
