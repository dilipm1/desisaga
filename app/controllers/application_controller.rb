class ApplicationController < ActionController::Base
  include Authentication
  include Pagy::Backend

  FREE_SHIPPING_THRESHOLD_PAISE = 99_900
  FLAT_SHIPPING_PAISE = 9_900
  MAX_ITEM_QUANTITY = 99
  MAX_CART_ITEMS = 50

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :cart_items, :cart_subtotal, :cart_count, :shipping_for,
                :free_shipping_threshold_paise, :next_festival_for_nav

  private
    def render_not_found
      respond_to do |format|
        format.html { render "errors/not_found", status: :not_found, formats: [ :html ] }
        format.any { head :not_found }
      end
    end

    # Used by blazer.yml before_action_method — must live in ApplicationController
    # so Blazer::BaseController (which inherits from it) can find it.
    def require_blazer_access
      return if current_user&.admin?

      respond_to do |format|
        format.html do
          if authenticated?
            redirect_to main_app.root_path, alert: "Admin access only."
          else
            redirect_to main_app.login_path, alert: "Admin access only."
          end
        end
        format.any { head :forbidden }
      end
    end

    def next_festival_for_nav
      @next_festival ||= Rails.cache.fetch([ "next_festival", Date.current, @selected_region ], expires_in: 1.hour) do
        Festivals.next_festival(region: @selected_region)
      end
    end

    def free_shipping_threshold_paise
      FREE_SHIPPING_THRESHOLD_PAISE
    end

    def cart
      session[:cart] ||= {}
    end

    def cart_items
      @cart_items ||= begin
        ids = cart.keys
        return [] if ids.empty?

        products_by_id = Product.where(id: ids).index_by { |p| p.id.to_s }
        cart.filter_map do |product_id, quantity|
          product = products_by_id[product_id.to_s]
          qty = quantity.to_i
          next unless product && qty.positive?

          CartItem.new(product: product, quantity: qty.clamp(1, MAX_ITEM_QUANTITY))
        end
      end
    end

    def reset_cart_memoization
      @cart_items = nil
    end

    def cart_count
      cart_items.sum(&:quantity)
    end

    def cart_subtotal
      cart_items.sum(&:line_total)
    end

    def shipping_for(subtotal)
      subtotal <= 0 || subtotal >= FREE_SHIPPING_THRESHOLD_PAISE ? 0 : FLAT_SHIPPING_PAISE
    end

    def add_to_cart(product_id, quantity = 1)
      key = product_id.to_s
      return false if !cart.key?(key) && cart.size >= MAX_CART_ITEMS

      cart[key] = (cart[key].to_i + quantity.to_i).clamp(1, MAX_ITEM_QUANTITY)
      reset_cart_memoization
      true
    end
end
