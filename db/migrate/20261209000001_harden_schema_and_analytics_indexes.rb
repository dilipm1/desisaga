class HardenSchemaAndAnalyticsIndexes < ActiveRecord::Migration[8.1]
  def up
    # Backfill NULLs / blank sentinels before enforcing NOT NULL & defaults
    execute "UPDATE products SET currency = 'INR' WHERE currency IS NULL OR currency = ''"
    execute "UPDATE products SET featured = 0 WHERE featured IS NULL"
    execute "UPDATE products SET in_stock = 1 WHERE in_stock IS NULL"
    execute "UPDATE products SET region = NULL WHERE region = '' OR region = 'default'"
    execute "UPDATE users SET role = 'customer' WHERE role IS NULL OR role = ''"
    execute "UPDATE recordings SET status = 'active' WHERE status IS NULL OR status = ''"

    change_column_default :products, :currency, from: nil, to: "INR"
    change_column_default :products, :featured, from: nil, to: false
    change_column_default :products, :in_stock, from: nil, to: true
    %i[ name slug price category currency featured in_stock ].each do |col|
      change_column_null :products, col, false
    end
    add_check_constraint :products, "price >= 0", name: "products_price_non_negative"
    add_index :products, :name unless index_exists?(:products, :name)
    add_index :products, :price unless index_exists?(:products, :price)
    add_index :products, %i[ category region ] unless index_exists?(:products, %i[ category region ])

    change_column_default :users, :role, from: nil, to: "customer"
    change_column_null :users, :role, false

    # Analytics & session indexes (stop full table scans on ahoy_visits & retention jobs)
    add_index :ahoy_visits, :started_at unless index_exists?(:ahoy_visits, :started_at)
    add_index :ahoy_events, :time unless index_exists?(:ahoy_events, :time)
    add_index :sessions, :created_at unless index_exists?(:sessions, :created_at)
    add_index :blazer_queries, :name, unique: true unless index_exists?(:blazer_queries, :name)

    # EPIC-6 hardening: drop unique constraint on product_recordables.slug so immutable versioning works,
    # remove redundant recordings.bucket_id index, and add creator/timeline indexes
    if index_exists?(:product_recordables, :slug, unique: true)
      remove_index :product_recordables, :slug
      add_index :product_recordables, :slug
    end
    add_index :product_recordables, :featured unless index_exists?(:product_recordables, :featured)
    add_index :product_recordables, :region unless index_exists?(:product_recordables, :region)

    if index_exists?(:recordings, :bucket_id, name: "index_recordings_on_bucket_id")
      remove_index :recordings, name: "index_recordings_on_bucket_id"
    end
    change_column_null :recordings, :status, false
    add_index :recordings, :creator_id unless index_exists?(:recordings, :creator_id)
    add_index :recordings, %i[ bucket_id status updated_at ] unless index_exists?(:recordings, %i[ bucket_id status updated_at ])
  end

  def down
    remove_index :recordings, %i[ bucket_id status updated_at ] if index_exists?(:recordings, %i[ bucket_id status updated_at ])
    remove_index :recordings, :creator_id if index_exists?(:recordings, :creator_id)
    change_column_null :recordings, :status, true
    add_index :recordings, :bucket_id, name: "index_recordings_on_bucket_id" unless index_exists?(:recordings, :bucket_id, name: "index_recordings_on_bucket_id")

    remove_index :product_recordables, :region if index_exists?(:product_recordables, :region)
    remove_index :product_recordables, :featured if index_exists?(:product_recordables, :featured)
    if index_exists?(:product_recordables, :slug)
      remove_index :product_recordables, :slug
      add_index :product_recordables, :slug, unique: true
    end

    remove_index :blazer_queries, :name if index_exists?(:blazer_queries, :name)
    remove_index :sessions, :created_at if index_exists?(:sessions, :created_at)
    remove_index :ahoy_events, :time if index_exists?(:ahoy_events, :time)
    remove_index :ahoy_visits, :started_at if index_exists?(:ahoy_visits, :started_at)

    change_column_null :users, :role, true
    change_column_default :users, :role, from: "customer", to: nil

    remove_index :products, %i[ category region ] if index_exists?(:products, %i[ category region ])
    remove_index :products, :price if index_exists?(:products, :price)
    remove_index :products, :name if index_exists?(:products, :name)
    remove_check_constraint :products, name: "products_price_non_negative"
    %i[ name slug price category currency featured in_stock ].each do |col|
      change_column_null :products, col, true
    end
    change_column_default :products, :in_stock, from: true, to: nil
    change_column_default :products, :featured, from: false, to: nil
    change_column_default :products, :currency, from: "INR", to: nil
  end
end
