class CartsController < ApplicationController
  allow_unauthenticated_access

  def show
    @cart_items = cart_items
  end

  def destroy
    session.delete(:cart)
    reset_cart_memoization
    redirect_to cart_path, notice: "Cart cleared.", status: :see_other
  end
end
