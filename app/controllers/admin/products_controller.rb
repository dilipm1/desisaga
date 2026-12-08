class Admin::ProductsController < Admin::BaseController
  before_action :set_product, only: %i[ show edit update destroy ]

  def index
    page_num = [ params[:page].to_i, 1 ].max
    @pagy, @products = pagy(Product.order(:name), limit: 20, page: page_num, params: {})
  rescue Pagy::OverflowError, Pagy::VariableError
    @pagy, @products = pagy(Product.order(:name), limit: 20, page: 1, params: {})
  end

  def show
    redirect_to edit_admin_product_path(@product)
  end

  def new
    @product = Product.new(currency: "INR", in_stock: true)
  end

  def create
    @product = Product.new(product_params)
    if @product.save
      redirect_to admin_products_path, notice: "Product added.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @product.update(product_params)
      redirect_to admin_products_path, notice: "Product updated.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @product.destroy!
    redirect_to admin_products_path, notice: "Product deleted.", status: :see_other
  end

  private
    def set_product
      @product = Product.find_by!(slug: params[:id].to_s)
    rescue ActiveRecord::RecordNotFound
      redirect_to admin_products_path, alert: "Product not found."
    end

    def product_params
      params.expect(product: [
        :name, :description, :price_in_rupees, :category, :region,
        :in_stock, :featured, :images, :tags, :ritual_contents
      ])
    end
end
