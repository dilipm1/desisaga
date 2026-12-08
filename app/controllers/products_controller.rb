class ProductsController < ApplicationController
  allow_unauthenticated_access

  SORT_ORDERS = {
    "name"       => { name: :asc, id: :asc },
    "price"      => { price: :asc, id: :asc },
    "price.desc" => { price: :desc, id: :asc }
  }.freeze

  def index
    # Terminate Meta crawler ®ion= entity-mangling loop cleanly at the controller edge
    if request.query_string.include?("%C2%AE") || request.query_string.include?("%c2%ae") || request.query_string.include?("\u00AE")
      redirect_to products_path, status: :moved_permanently
      return
    end

    @selected_sort     = params[:sort].presence_in(SORT_ORDERS.keys) || "name"
    @selected_category = params[:category].presence_in(Product::CATEGORIES)
    @selected_region   = params[:region].presence_in(Product::DISPLAY_REGIONS)
    @query             = params[:q].is_a?(String) ? params[:q].strip.first(100).presence : nil

    scope = Product.order(SORT_ORDERS[@selected_sort])
    scope = scope.in_category(@selected_category) if @selected_category
    scope = scope.in_region(@selected_region) if @selected_region
    scope = scope.search(@query) if @query

    permitted_query = {
      category: @selected_category,
      region: @selected_region,
      q: @query,
      sort: (@selected_sort unless @selected_sort == "name")
    }.compact

    page_num = [ params[:page].to_i, 1 ].max
    @pagy, @products = pagy(scope, limit: 12, page: page_num, params: permitted_query)
  rescue Pagy::OverflowError, Pagy::VariableError
    @pagy, @products = pagy(scope, limit: 12, page: 1, params: permitted_query)
  end

  def show
    @product = Product.find_by!(slug: params[:slug].to_s)
    ahoy.track "product_viewed", {
      product_id: @product.id,
      name: @product.name,
      category: @product.category,
      region: @product.region,
      price: @product.price
    }
  rescue ActiveRecord::RecordNotFound
    render_not_found
  end
end
