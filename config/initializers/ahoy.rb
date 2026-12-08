class Ahoy::Store < Ahoy::DatabaseStore
  EXCLUDED_PATH_PREFIXES = %w[ /up /login /logout /session /passwords /admin /404 /500 ].freeze

  def exclude?
    return true if super
    return true unless request
    return true if EXCLUDED_PATH_PREFIXES.any? { |p| request.path == p || request.path.start_with?("#{p}/") }
    return true if request.query_string.include?("%C2%AE") || request.query_string.include?("%c2%ae") || request.query_string.include?("\u00AE")
    return true if controller&.action_name == "not_found"

    false
  end
end

# Track visits server-side (no JS beacon needed — works with Turbo)
Ahoy.api = false
Ahoy.server_side_visits = true

# Cookie-based visitor tracking (first-party, HttpOnly + Secure in prod)
Ahoy.cookie_options = {
  same_site: :lax,
  httponly: true,
  secure: Rails.env.production?
}

# Mask IPs for privacy (GDPR / India DPDP friendly)
Ahoy.mask_ips = true

# No geocoding at MVP — add geocoder gem later if needed
Ahoy.geocode = false

# Track bots? No — keeps data clean
Ahoy.track_bots = false
