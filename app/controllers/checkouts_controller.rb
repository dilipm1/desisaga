class CheckoutsController < ApplicationController
  allow_unauthenticated_access
  before_action :require_cart_items, only: %i[ show create ]
  rate_limit to: 10, within: 5.minutes, only: :create,
             with: -> { redirect_to cart_path, alert: "Too many checkout attempts. Try again shortly.", status: :see_other }

  def show
    ahoy.track "checkout_started", { item_count: cart_count, subtotal: cart_subtotal }
  end

  # Stripe test-mode placeholder — real payments come later.
  def create
    unavailable = cart_items.reject { |item| item.product.in_stock? }
    if unavailable.any?
      redirect_to cart_path, alert: "#{unavailable.map(&:name).to_sentence} currently out of stock.", status: :see_other
      return
    end

    ahoy.track "order_placed", { item_count: cart_count, subtotal: cart_subtotal }
    session.delete(:cart)
    reset_cart_memoization
    flash[:order_placed] = true
    redirect_to checkout_success_path, status: :see_other
  end

  def success
    redirect_to products_path unless flash[:order_placed]
  end

  private
    def require_cart_items
      if cart_items.empty?
        redirect_to products_path, alert: "Your cart is empty — add a hamper first."
      end
    end
end
