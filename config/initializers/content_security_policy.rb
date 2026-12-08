# Content Security Policy — enabled in report-only mode first while verifying Blazer inline scripts.
# Flip content_security_policy_report_only = false once verified clean in production.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src     :self
    policy.font_src        :self, "https://fonts.gstatic.com", :data
    policy.img_src         :self, "https://images.pexels.com", :https, :data
    policy.object_src      :none
    policy.script_src      :self
    policy.style_src       :self, "https://fonts.googleapis.com", :unsafe_inline
    policy.connect_src     :self
    policy.base_uri        :self
    policy.form_action     :self
    policy.frame_ancestors :none
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[ script-src ]
  config.content_security_policy_report_only = true
end
