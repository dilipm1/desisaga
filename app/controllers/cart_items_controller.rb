class CartItemsController < ApplicationController
  allow_unauthenticated_access

  def create
    product_id = Integer(params[:product_id], exception: false)
    product = product_id && Product.find_by(id: product_id)
    unless product
      redirect_to products_path, alert: "Product not found.", status: :see_other
      return
    end

    unless product.in_stock?
      redirect_to product_path(product), alert: "#{product.name} is currently out of stock.", status: :see_other
      return
    end

    unless add_to_cart(product.id)
      redirect_to cart_path, alert: "Your cart is full (max #{MAX_CART_ITEMS} distinct items).", status: :see_other
      return
    end

    ahoy.track "add_to_cart", {
      product_id: product.id,
      name: product.name,
      category: product.category,
      region: product.region,
      price: product.price
    }
    redirect_back_or_to product_path(product), notice: "#{product.name} added to your cart."
  end

  def update
    quantity = params[:quantity].to_i
    return destroy_and_redirect if quantity < 1

    product_id = Integer(params[:id], exception: false)
    product = product_id && Product.find_by(id: product_id)
    unless product&.in_stock?
      cart.delete(params[:id].to_s)
      reset_cart_memoization
      redirect_to cart_path, alert: "Item is no longer available.", status: :see_other
      return
    end

    cart[product.id.to_s] = quantity.clamp(1, MAX_ITEM_QUANTITY)
    reset_cart_memoization
    redirect_to cart_path, status: :see_other
  end

  def destroy
    destroy_and_redirect
  end

  private
    def destroy_and_redirect
      cart.delete(params[:id].to_s)
      reset_cart_memoization
      redirect_to cart_path, status: :see_other
    end
end
