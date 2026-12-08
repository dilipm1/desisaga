products = [
  {
    slug: "diwali-delight-hamper",
    name: "Diwali Delight Hamper",
    description: "Celebrate the festival of lights with this curated Diwali hamper featuring handcrafted clay diyas, organic rangoli colors, premium sweets box, and a decorative aarti thali. Perfect for gifting family and friends during Diwali celebrations.",
    price: 249900,
    category: "Diwali",
    images: [ "https://images.pexels.com/photos/10182772/pexels-photo-10182772.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: true,
    tags: [ "diwali", "gift", "festive", "sweets", "diya" ],
    ritual_contents: [ "clay diyas", "organic rangoli colors", "sweets box", "aarti thali" ]
  },
  {
    slug: "complete-puja-kit",
    name: "Complete Puja Kit",
    description: "Everything you need for a traditional Hindu puja. Includes brass aarti thali, camphor, incense sticks, haldi, kumkum, rice grains, coconut, flowers, and a detailed puja guide. Ideal for daily worship or special occasions.",
    price: 189900,
    category: "Puja",
    images: [ "https://images.pexels.com/photos/35407778/pexels-photo-35407778.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: true,
    tags: [ "puja", "worship", "brass", "thali", "ritual" ],
    ritual_contents: [ "brass aarti thali", "camphor", "incense sticks", "haldi", "kumkum", "rice grains", "coconut", "flowers", "puja guide" ]
  },
  {
    slug: "wedding-blessing-box",
    name: "Wedding Blessing Box",
    description: "A beautiful gift box for Indian weddings containing mangalsutra, sindoor, shagun envelope, dried fruits, sweets, and a blessed photo frame. Thoughtfully packaged in a traditional red and gold box.",
    price: 349900,
    category: "Wedding",
    images: [ "https://images.pexels.com/photos/18897125/pexels-photo-18897125.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: true,
    tags: [ "wedding", "mangalsutra", "sindoor", "gift", "shagun" ],
    ritual_contents: [ "mangalsutra", "sindoor", "shagun envelope", "dried fruits", "sweets", "blessed photo frame" ]
  },
  {
    slug: "griha-pravesh-set",
    name: "Griha Pravesh Set",
    description: "Welcome prosperity into your new home with this housewarming set featuring a Ganesh idol, silver-plated Kalash, coconut, rice, kumkum, and a decorative toran. Complete with a guided griha pravesh puja manual.",
    price: 279900,
    category: "Housewarming",
    images: [ "https://images.pexels.com/photos/18849556/pexels-photo-18849556.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: false,
    tags: [ "housewarming", "griha pravesh", "ganesh", "kalash", "new home" ],
    ritual_contents: [ "Ganesh idol", "silver-plated Kalash", "coconut", "rice", "kumkum", "decorative toran", "puja manual" ]
  },
  {
    slug: "navratri-celebration-pack",
    name: "Navratri Celebration Pack",
    description: "Get ready for nine nights of devotion and dance. Includes dandiya sticks, garba accessories, goddess Durga idol, navratri puja samagri, and a colorful chunri. Perfect for both prayer and celebration.",
    price: 199900,
    category: "Navratri",
    images: [ "https://images.pexels.com/photos/17264037/pexels-photo-17264037.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: false,
    tags: [ "navratri", "durga puja", "dandiya", "garba", "festival" ],
    ritual_contents: [ "dandiya sticks", "garba accessories", "goddess Durga idol", "navratri puja samagri", "colorful chunri" ]
  },
  {
    slug: "raksha-bandhan-special",
    name: "Raksha Bandhan Special",
    description: "Celebrate the bond of siblings with this special Rakhi set featuring handcrafted rakhis, roli-chawal, chocolates, and a personalized message card. Available in sets of 2, 3, or 5 rakhis.",
    price: 149900,
    category: "Raksha Bandhan",
    images: [ "https://images.pexels.com/photos/15474159/pexels-photo-15474159.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: true,
    tags: [ "raksha bandhan", "rakhi", "siblings", "gift", "chocolate" ],
    ritual_contents: [ "handcrafted rakhis", "roli-chawal", "chocolates", "personalized message card" ]
  },
  {
    slug: "holi-colors-gift-box",
    name: "Holi Colors Gift Box",
    description: "Make this Holi vibrant and safe with organic herbal colors, gujiya sweets, thandai mix, and a water gun. All colors are skin-safe and eco-friendly. Packaged in a splash-proof gift box.",
    price: 129900,
    category: "Holi",
    images: [ "https://images.pexels.com/photos/2041707/pexels-photo-2041707.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: false,
    tags: [ "holi", "colors", "organic", "gujiya", "festival" ],
    ritual_contents: [ "organic herbal colors", "gujiya sweets", "thandai mix", "water gun" ]
  },
  {
    slug: "ganesh-chaturthi-kit",
    name: "Ganesh Chaturthi Kit",
    description: "Welcome Lord Ganesha with this complete kit including an eco-friendly Ganesh idol, puja samagri, modak ingredients, durva grass, red flowers, and aarti book. Sustainable and traditional.",
    price: 219900,
    category: "Ganesh Chaturthi",
    images: [ "/images/festivals/ganesh_idol.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "ganesh chaturthi", "ganesh", "eco-friendly", "modak", "puja" ],
    ritual_contents: [ "eco-friendly Ganesh idol", "puja samagri", "modak ingredients", "durva grass", "red flowers", "aarti book" ]
  },
  # === Regional Sankranti / Pongal variants ===
  {
    slug: "thai-pongal-harvest",
    name: "Thai Pongal Harvest Hamper (Tamil Nadu)",
    description: "Four-day Pongal the Tamil way — pongal pot, sugarcane, kolam powder, jaggery, turmeric, banana leaves. For Thai Pongal / Makara Sankranti as celebrated in Tamil Nadu.",
    price: 259900,
    category: "Sankranti",
    region: "tamil-nadu",
    images: [ "/images/regions/thai-pongal-harvest.jpg" ],
    in_stock: true,
    featured: true,
    tags: [ "pongal", "thai pongal", "sankranti", "tamil", "harvest" ],
    ritual_contents: [ "pongal pot", "sugarcane", "kolam powder", "jaggery", "turmeric", "banana leaves" ]
  },
  {
    slug: "uttarayan-kite-hamper",
    name: "Uttarayan Kite Hamper (Gujarat)",
    description: "Uttarayan from the rooftops — designer kites, manjha, til-gud chikki, undhiyu mix. Makara Sankranti as Uttarayan in Gujarat & Rajasthan.",
    price: 229900,
    category: "Sankranti",
    region: "gujarat",
    images: [ "/images/regions/uttarayan-kite-hamper.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "uttarayan", "sankranti", "gujarat", "kite", "til-gud" ],
    ritual_contents: [ "designer kites", "manjha", "til-gud chikki", "undhiyu mix", "sesame" ]
  },
  {
    slug: "maghi-lohri-hamper",
    name: "Maghi Lohri Hamper (Punjab)",
    description: "Maghi / Lohri bonfire hamper — gur, til, popcorn, peanuts, gajak. Makar Sankranti as Maghi in Punjab & Haryana.",
    price: 199900,
    category: "Sankranti",
    region: "punjab",
    images: [ "/images/regions/maghi-lohri-punjab-v2.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "maghi", "lohri", "sankranti", "punjab", "gur" ],
    ritual_contents: [ "gur", "til", "popcorn", "peanuts", "gajak", "rewari" ]
  },
  {
    slug: "sankranti-ellu-bella-karnataka",
    name: "Ellu Bella Sankranti Hamper (Karnataka)",
    description: "Karnataka Sankranti (Kanuma / Mattu Pongal) — cattle puja: turmeric & kumkum for cow/bull forehead, oil for horns, mango leaves & marigold thoranams around sheds, bright horn paint, plus cleaned agri implements, ellu bella & sugarcane.",
    price: 219900,
    category: "Sankranti",
    region: "karnataka",
    images: [ "/images/regions/ellu-bella-karnataka-v2.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "sankranti", "karnataka", "ellu bella", "kanuma", "mattu pongal", "cattle" ],
    ritual_contents: [ "turmeric", "kumkum", "oil (horn/body)", "mango leaves", "marigold flowers", "horn paint", "agricultural implements", "ellu bella", "sugarcane", "coconut" ]
  },
  {
    slug: "sankranti-bhogi-andhra",
    name: "Bhogi Sankranti Hamper (Andhra Pradesh)",
    description: "Andhra Sankranti — 4-day Pedda Panduga: Bhogi mantalu, gobbemmalu (cow-dung with pasupu-kumkuma & marigold), haridasu, basavanna (gangireddu), big muggulu, ariselu & pulagam. Sugarcane + banana + ellu.",
    price: 239900,
    category: "Sankranti",
    region: "andhra-pradesh",
    images: [ "/images/regions/sankranti-bhogi-andhra.jpg" ],
    in_stock: true,
    featured: true,
    tags: [ "sankranti", "andhra", "bhogi", "gobbemmalu", "muggu", "haridasu", "ariselu" ],
    ritual_contents: [ "gobbemmalu kit", "pasupu-kumkuma", "marigold", "ariselu", "pulagam mix", "sugarcane", "banana" ]
  },
  {
    slug: "sankranti-kanuma-telangana",
    name: "Kanuma Sankranti Hamper (Telangana)",
    description: "Telangana Sankranti — Bhogi, Makara Sankranti, Kanuma: gobbemmalu, haridasu & gangireddu (decorated Nandi), muggulu, polelu, sakinalu, garelu, sugarcane. Same sun-transit, Telugu ritual.",
    price: 239900,
    category: "Sankranti",
    region: "telangana",
    images: [ "/images/regions/kanuma-sankranti-telangana-v2.jpg" ],
    in_stock: true,
    featured: true,
    tags: [ "sankranti", "telangana", "kanuma", "gobbemmalu", "gangireddu", "muggu" ],
    ritual_contents: [ "gobbemmalu", "muggu powder", "polelu", "sakinalu", "garelu", "sugarcane" ]
  },
  # === Ugadi / Yugadi / Gudi Padwa variants ===
  {
    slug: "yugadi-pachadi-karnataka",
    name: "Yugadi Pachadi Hamper (Karnataka)",
    description: "Karnataka Yugadi — pachadi (6 tastes), mango leaves torana, muggulu rangoli, neem. Luni-Solar new year as Yugadi.",
    price: 189900,
    category: "Ugadi",
    region: "karnataka",
    images: [ "/images/regions/yugadi-pachadi-karnataka.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "yugadi", "ugadi", "karnataka", "pachadi", "muggulu" ],
    ritual_contents: [ "pachadi ingredients", "mango leaves", "neem", "jaggery", "muggulu rangoli" ]
  },
  {
    slug: "gudi-padwa-maharashtra",
    name: "Gudi Padwa Hamper (Maharashtra)",
    description: "Maharashtra Gudi Padwa — gudi, neem, shrikhand, mango toran. Same tithi as Ugadi.",
    price: 189900,
    category: "Ugadi",
    region: "maharashtra",
    images: [ "/images/regions/gudi-padwa-maharashtra.jpg" ],
    in_stock: true,
    featured: true,
    tags: [ "gudi padwa", "ugadi", "maharashtra", "gudi", "shrikhand" ],
    ritual_contents: [ "gudi", "neem leaves", "shrikhand mix", "mango toran", "saree" ]
  },
  # === Vaisakhi / Solar New Year variants ===
  {
    slug: "vaisakhi-punjab-harvest",
    name: "Vaisakhi Harvest Hamper (Punjab)",
    description: "Punjab Vaisakhi — wheat stalks, jaggery, phulkari, gurudwara prasad. Solar new year as Vaisakhi.",
    price: 249900,
    category: "Vaisakhi",
    region: "punjab",
    images: [ "/images/regions/vaisakhi-punjab-v2.jpg" ],
    in_stock: true,
    featured: true,
    tags: [ "vaisakhi", "baisakhi", "punjab", "harvest" ],
    ritual_contents: [ "wheat", "jaggery", "phulkari dupatta", "prasad" ]
  },
  {
    slug: "puthandu-tamil-new-year",
    name: "Puthandu Hamper (Tamil Nadu)",
    description: "Tamil Puthandu — mango pachadi, kolam, banana leaves, neem. Solar new year as Puthandu.",
    price: 199900,
    category: "Vaisakhi",
    region: "tamil-nadu",
    images: [ "/images/regions/puthandu-tamil-v2.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "puthandu", "tamil new year", "kolam", "mango" ],
    ritual_contents: [ "mango pachadi", "kolam powder", "banana leaves", "neem flowers" ]
  },
  {
    slug: "vishu-kerala-kani",
    name: "Vishu Kani Hamper (Kerala)",
    description: "Kerala Vishu — kani konna, gold, rice, cucumber, mirror. Solar new year as Vishu.",
    price: 239900,
    category: "Vaisakhi",
    region: "kerala",
    images: [ "/images/regions/vishu-kerala-v2.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "vishu", "kerala", "kani", "konna" ],
    ritual_contents: [ "kani konna flowers", "gold coin", "rice", "cucumber", "mirror" ]
  },
  # === Other pan-Indian bases ===
  {
    slug: "maha-shivratri-bilva",
    name: "Maha Shivratri Bilva Hamper",
    description: "Maha Shivratri night vigil — bilva leaves, milk, dhatura, rudraksha, bhasma. Phalguna Krishna Chaturdashi.",
    price: 169900,
    category: "Shivratri",
    images: [ "https://images.pexels.com/photos/1258865/pexels-photo-1258865.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: false,
    tags: [ "shivratri", "shiva", "bilva", "rudraksha" ],
    ritual_contents: [ "bilva leaves", "milk", "dhatura", "rudraksha", "bhasma" ]
  },
  {
    slug: "rama-navami-ayodhya",
    name: "Rama Navami Ayodhya Hamper",
    description: "Rama Navami — tulsi, prasad, diya, Ayodhya chandan. Chaitra Shukla Navami madhyahna.",
    price: 179900,
    category: "Rama Navami",
    images: [ "https://images.pexels.com/photos/289587/pexels-photo-289587.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: false,
    tags: [ "rama navami", "rama", "ayodhya", "tulsi" ],
    ritual_contents: [ "tulsi", "prasad", "diya", "chandan" ]
  },
  {
    slug: "janmashtami-makhan",
    name: "Janmashtami Makhan Hamper",
    description: "Krishna Janmashtami — makhan, flute, peacock feather, curd pot, Gokulashtami handi. Bhadrapada Krishna Ashtami.",
    price: 209900,
    category: "Janmashtami",
    images: [ "https://images.pexels.com/photos/38731156/pexels-photo-38731156.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: false,
    tags: [ "janmashtami", "krishna", "makhan", "gokulashtami" ],
    ritual_contents: [ "makhan", "flute", "peacock feather", "curd pot", "handi" ]
  },
  {
    slug: "onam-sadhya-kerala",
    name: "Onam Sadhya Hamper (Kerala)",
    description: "Kerala Onam — pookalam kit, sadhya banana leaves, payasam mix, boat race flag. Thiruvonam in Chingam.",
    price: 269900,
    category: "Onam",
    region: "kerala",
    images: [ "https://images.pexels.com/photos/6157052/pexels-photo-6157052.jpeg?auto=compress&cs=tinysrgb&w=800" ],
    in_stock: true,
    featured: true,
    tags: [ "onam", "kerala", "sadhya", "pookalam", "thiruvonam" ],
    ritual_contents: [ "pookalam flowers", "banana leaves", "payasam mix", "sadhya spices" ]
  },
  {
    slug: "dussehra-vijaydashami",
    name: "Dussehra Vijayadashami Hamper",
    description: "Vijayadashami — shami leaves, vermillion, Ravana effigy, weapon puja. Ashwin Shukla Dashami.",
    price: 189900,
    category: "Dussehra",
    images: [ "/images/festivals/rama_ravana_vijay.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "dussehra", "vijayadashami", "dasara", "mysore" ],
    ritual_contents: [ "shami leaves", "vermillion", "weapon puja kit", "mysore pak" ]
  },
  {
    slug: "chhath-puja-bihar",
    name: "Chhath Puja Hamper (Bihar)",
    description: "Bihar Chhath — soop, thekua, coconut, sugarcane, sindoor, arghya lota. Kartik Shukla Shashthi Sun worship.",
    price: 199900,
    category: "Chhath Puja",
    region: "bihar",
    images: [ "/images/regions/chhath-puja-bihar.jpg" ],
    in_stock: true,
    featured: false,
    tags: [ "chhath", "bihar", "thekua", "soop", "surya" ],
    ritual_contents: [ "soop", "thekua", "coconut", "sugarcane", "sindoor", "lota" ]
  }
]

products.each do |attrs|
  product = Product.find_or_initialize_by(slug: attrs[:slug])
  if product.new_record?
    product.assign_attributes(attrs.merge(currency: "INR"))
  else
    # Refresh seeded image paths so replaced v2 regional images propagate idempotently
    product.images = attrs[:images]
  end
  product.save!
end

admin_email = ENV.fetch("ADMIN_EMAIL", "admin@desisaga.com").strip.downcase
admin = User.find_or_initialize_by(email_address: admin_email)
admin.name ||= "Desi Saga Admin"
admin.role = "admin"
if admin.new_record?
  admin.password = if Rails.env.production?
    ENV.fetch("ADMIN_PASSWORD")
  else
    ENV["ADMIN_PASSWORD"].presence || SecureRandom.base58(20)
  end
end
admin.save!

# ── Blazer starter queries (IST-aware, bot/login-noise excluded) ─────────────
puts "Seeding Blazer analytics queries..." unless Rails.env.test?

bot_noise_filter = "(landing_page IS NULL OR (landing_page NOT LIKE '%/login%' AND landing_page NOT LIKE '%®ion%' AND landing_page NOT LIKE '%C2%AEion%'))"

blazer_queries = [
  {
    name: "📈 Daily visits (last 30 days)",
    description: "Total visits and unique visitors per day (IST, excludes /login probes & crawl trap)",
    statement: <<~SQL
      SELECT
        DATE(started_at, '+5 hours', '+30 minutes') AS day,
        COUNT(*) AS visits,
        COUNT(DISTINCT visitor_token) AS unique_visitors
      FROM ahoy_visits
      WHERE started_at >= datetime('now', '-30 days')
        AND #{bot_noise_filter}
      GROUP BY day
      ORDER BY day DESC
    SQL
  },
  {
    name: "🛍️ Most viewed products (last 30 days)",
    description: "product_viewed events sorted by count",
    statement: <<~SQL
      SELECT
        json_extract(properties, '$.product_id') AS product_id,
        json_extract(properties, '$.name') AS product,
        json_extract(properties, '$.category') AS category,
        json_extract(properties, '$.region') AS region,
        COUNT(*) AS views,
        COUNT(DISTINCT visit_id) AS unique_visits
      FROM ahoy_events
      WHERE name = 'product_viewed'
        AND time >= datetime('now', '-30 days')
      GROUP BY product_id, product, category, region
      ORDER BY views DESC
      LIMIT 20
    SQL
  },
  {
    name: "🛒 Add-to-cart events (last 30 days)",
    description: "Products added to cart most often",
    statement: <<~SQL
      SELECT
        json_extract(properties, '$.product_id') AS product_id,
        json_extract(properties, '$.name') AS product,
        json_extract(properties, '$.category') AS category,
        COUNT(*) AS add_to_cart_count,
        COUNT(DISTINCT visit_id) AS unique_visits
      FROM ahoy_events
      WHERE name = 'add_to_cart'
        AND time >= datetime('now', '-30 days')
      GROUP BY product_id, product, category
      ORDER BY add_to_cart_count DESC
      LIMIT 20
    SQL
  },
  {
    name: "💰 Orders placed (last 30 days)",
    description: "Demo checkout completions with subtotals (IST)",
    statement: <<~SQL
      SELECT
        DATE(time, '+5 hours', '+30 minutes') AS day,
        COUNT(*) AS orders,
        ROUND(COALESCE(SUM(CAST(json_extract(properties, '$.subtotal') AS REAL)), 0) / 100.0, 2) AS total_rupees
      FROM ahoy_events
      WHERE name = 'order_placed'
        AND time >= datetime('now', '-30 days')
      GROUP BY day
      ORDER BY day DESC
    SQL
  },
  {
    name: "🔄 Funnel: view → cart → checkout → order",
    description: "Single-scan conversion funnel (events + unique visits, last 30 days)",
    statement: <<~SQL
      WITH steps(step, ord) AS (
        VALUES ('product_viewed', 1), ('add_to_cart', 2), ('checkout_started', 3), ('order_placed', 4)
      ),
      counts AS (
        SELECT name, COUNT(*) AS events, COUNT(DISTINCT visit_id) AS unique_visits
        FROM ahoy_events
        WHERE name IN ('product_viewed', 'add_to_cart', 'checkout_started', 'order_placed')
          AND time >= datetime('now', '-30 days')
        GROUP BY name
      )
      SELECT s.step, COALESCE(c.events, 0) AS events, COALESCE(c.unique_visits, 0) AS unique_visits
      FROM steps s
      LEFT JOIN counts c ON c.name = s.step
      ORDER BY s.ord
    SQL
  },
  {
    name: "📊 Events by category (last 30 days)",
    description: "Which festival categories get the most engagement",
    statement: <<~SQL
      SELECT
        json_extract(properties, '$.category') AS category,
        name AS event,
        COUNT(*) AS count
      FROM ahoy_events
      WHERE name IN ('product_viewed', 'add_to_cart')
        AND time >= datetime('now', '-30 days')
        AND json_extract(properties, '$.category') IS NOT NULL
      GROUP BY category, event
      ORDER BY count DESC
    SQL
  },
  {
    name: "🌍 Traffic by device type (last 30 days)",
    description: "Desktop vs mobile split (excludes /login probes & crawl trap)",
    statement: <<~SQL
      SELECT device_type, COUNT(*) AS visits
      FROM ahoy_visits
      WHERE started_at >= datetime('now', '-30 days')
        AND device_type IS NOT NULL
        AND #{bot_noise_filter}
      GROUP BY device_type
      ORDER BY visits DESC
    SQL
  },
  {
    name: "🔗 Top referrers (last 30 days)",
    description: "External referring domains (excludes self-referrals & /login probes)",
    statement: <<~SQL
      SELECT
        COALESCE(NULLIF(referring_domain, ''), referrer) AS source,
        COUNT(*) AS visits
      FROM ahoy_visits
      WHERE started_at >= datetime('now', '-30 days')
        AND (referring_domain IS NOT NULL AND referring_domain != '' AND referring_domain NOT LIKE '%desisaga.com')
        AND #{bot_noise_filter}
      GROUP BY source
      ORDER BY visits DESC
      LIMIT 20
    SQL
  }
]

blazer_queries.each do |attrs|
  query = Blazer::Query.find_or_initialize_by(name: attrs[:name])
  query.assign_attributes(
    statement: attrs[:statement],
    description: attrs[:description],
    data_source: "main",
    creator_id: query.creator_id || admin.id
  )
  query.save!
end

puts "Blazer queries seeded: #{Blazer::Query.count} total" unless Rails.env.test?
