class PagesController < ApplicationController
  allow_unauthenticated_access

  def home
    @selected_region = params[:region].presence_in(Product::DISPLAY_REGIONS)
    @next_festival = next_festival_for_nav

    featured = Product.featured.order(:name)
    regional = @selected_region.present? ? featured.where(region: @selected_region).limit(4).to_a : []
    @featured_products = regional.presence || featured.limit(4)
  end

  def coming_soon; end

  def about; end
end
