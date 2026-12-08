require "active_support/core_ext/integer/time"
require "ipaddr"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.action_controller.perform_caching = true

  # Short default cache for unfingerprinted files under public/ (robots.txt, images, error pages);
  # fingerprinted /assets/* are served with immutable headers by Propshaft / Thruster.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.hour.to_i}" }

  config.active_storage.service = :local

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true
  config.force_ssl = true
  config.ssl_options = {
    redirect: { exclude: ->(request) { request.path == "/up" } },
    hsts: { expires: 1.year, subdomains: true, preload: false }
  }

  config.log_tags = [ :request_id, :remote_ip ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.silence_healthcheck_path = "/up"
  config.active_support.report_deprecations = false

  config.cache_store = :solid_cache_store

  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }

  config.action_mailer.default_url_options = { host: "desisaga.com", protocol: "https" }
  if Rails.application.credentials.dig(:smtp, :address).present?
    config.action_mailer.raise_delivery_errors = true
    config.action_mailer.smtp_settings = {
      address:              Rails.application.credentials.dig(:smtp, :address),
      port:                 Rails.application.credentials.dig(:smtp, :port) || 587,
      user_name:            Rails.application.credentials.dig(:smtp, :user_name),
      password:             Rails.application.credentials.dig(:smtp, :password),
      authentication:       :plain,
      enable_starttls_auto: true
    }
  end

  config.i18n.fallbacks = true
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [ :id ]

  # Trust Cloudflare edge ranges alongside RFC1918 proxies so request.remote_ip & rate_limit
  # preserve real client IPs once Cloudflare (Gate B1) is enabled.
  cloudflare_proxies = %w[
    173.245.48.0/20 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22
    141.101.64.0/18 108.162.192.0/18 190.93.240.0/20 188.114.96.0/20
    197.234.240.0/22 198.41.128.0/17 162.158.0.0/15 104.16.0.0/13
    104.24.0.0/14 172.64.0.0/13 131.0.72.0/22
    2400:cb00::/32 2606:4700::/32 2803:f800::/32 2405:b500::/32
    2405:8100::/32 2a06:98c0::/29 2c0f:f248::/32
  ].map { |cidr| IPAddr.new(cidr) }
  config.action_dispatch.trusted_proxies = ActionDispatch::RemoteIp::TRUSTED_PROXIES + cloudflare_proxies

  config.hosts = [
    "desisaga.com",
    "www.desisaga.com"
  ]
  config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
