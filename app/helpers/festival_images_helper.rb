module FestivalImagesHelper
  CONFIG_PATH = Rails.root.join("config/festival_images.yml").freeze

  def festival_image_for(category, region: nil)
    FestivalImagesHelper.image_for(category, region: region)
  end

  def self.festival_images_config
    @festival_images_config ||= (YAML.safe_load_file(CONFIG_PATH) || {}).freeze
  rescue StandardError => e
    Rails.logger&.warn("[FestivalImagesHelper] failed to load config: #{e.message}") if defined?(Rails)
    {}.freeze
  end

  def self.image_for(category, region: nil)
    cfg = festival_images_config
    (region.present? && cfg.dig("regions", category.to_s, region.to_s)) ||
      cfg.dig("festivals", category.to_s) ||
      cfg["default"]
  end
end
