# Desi Saga — Full Deep Code & Infrastructure Audit Report

**Audit Date:** 2026-12-09 (IST)  
**Repository:** `/home/dilipm/Projects/desisaga` (`main` @ `94b46e3`, Rails `8.1.3.1`, Ruby `4.0.6`, SQLite 3)  
**Production Target:** Hetzner CX23 `nbg1` (`ubuntu-4gb-nbg1-2`, `2.28.69.167`) serving `desisaga.com`, `www.desisaga.com`, and `meetings.desisaga.com` (Nextcloud 35 + Talk + MariaDB 10.11)  
**Mode:** Strictly read-only audit (zero application code edits, zero production mutations; ephemeral local Rails & Docker test containers torn down cleanly after verification)

> **Post-Audit Remediation & Live Deploy Update (2026-12-09 — Live @ `69367ce`):**  
> All 6 Code Optimization Waves (`a7c7147..69367ce`) were implemented, verified under Ruby `4.0.10` / Rails `8.1.4.1` (**0 CVEs, 0 Brakeman warnings, 0 RuboCop offenses, 57 tests / 468 assertions green**), and **deployed live to `https://desisaga.com`** alongside approved Hetzner host maintenance (`journald` `500M` cap → `209 MB`, `/etc/docker/daemon.json` `10m×3`, 52 Ubuntu updates + kernel **`7.0.0-48-generic`** reboot, confirmed 0 FreshRSS traces on host). Post-deploy live metrics: `desisaga-web` RSS **`965 → 249.2 MiB` (-74%)**, host RAM **`1.0 / 3.7 GiB` (`2.7 GiB` avail)**, disk **`8.5 / 38 GB` (24%, 28 GB free)**, Tailwind CSS **`9.7 KB` gzipped (-82%)**.
> - **Resolved & Live:** `AUD-001`–`AUD-008`, `AUD-010`, `AUD-012`–`AUD-026`, `AUD-029`–`AUD-030`, kernel/`journald`/Docker-log parts of `AUD-009`, and server-side Cloudflare prerequisites of `AUD-028`.
> - **Remaining / Parked (Consolidated in [`AGENTS.md`](../../AGENTS.md)):** Manual Cloudflare B1 DNS cutover & removing dangling `myrss.desisaga.com` A record + DMARC/CAA (`AUD-028`); parked host ops — off-site backups, UFW/`fail2ban`/SSH hardening, optional swap (`AUD-009`), SMTP port 587 relay (`AUD-011`); and Nextcloud app-level items (`AUD-027`).

---

## 1. Executive Summary & Health Scorecard

The codebase and infrastructure were audited across **every source file line by line** (163 tracked/workspace files across `app/`, `lib/`, `config/`, `db/`, `test/`, `public/`, `scripts/`, `.github/`, `Dockerfile`), automated static/CVE/lint/test tooling, ephemeral local native Rails & production-mirror Docker builds, external DNS/TLS/HTTP probes, and live read-only SSH inspection of Hetzner.

While the core Rails 8.1 application responds quickly at compute time (**4–20 ms**, idle CPU 99–100%) and existing unit/integration tests pass (20 runs, 113 assertions), the audit uncovered **multiple Critical live production security vulnerabilities, a corrupt 7.2 MB PDF masquerading as a product JPEG causing live HTTP 500s, 73 unique Ruby gem CVEs, 9+ off-by-one-month Panchang festival dates in 2027–2030, a broken storefront cart link & mobile menu, container image leakage, and the exact code root causes of both the 96.5% Meta crawl trap and the 68.3% `/login` Ahoy database flood.**

| Domain | Grade | Headline Verdict |
|---|---|---|
| **Application Security** | **F** | 2 live Critical vulnerabilities (`BasecampCallbacksController` unauth `.env` write + `public/basecamp-callback.html` DOM XSS with zero CSP); Blazer has RW SQLite access; 404s redirect to `/login`; blank password resets succeed. |
| **Dependency Supply Chain** | **D-** | `bundler-audit` flags **73 unique advisories** (4 Critical in `activestorage`, `image_processing`, `websocket-driver`; 12+ High in `actionpack`, `rack`, `net-ssh`, `msgpack`; 9 in `puma`). JS importmap: 0 CVEs. |
| **Code Quality, Data & Tests** | **C-** | 20/20 tests pass, Brakeman 0 warnings — but `bin/rails test:system` crashes (`LoadError` / CI broken), RuboCop has 24 offenses (`db/seeds.rb`), `Product`/`Admin CRUD`/`Panchang`/`Cart` have zero dedicated tests, 9+ 2027–2030 dates are off by a month, UTC timezone bug. |
| **Storefront UX, Assets & SEO** | **D** | Navbar Cart icon links to `/coming-soon` instead of `/cart`; mobile hamburger throws Stimulus error; `sankranti-ellu-bella-karnataka.jpg` is a 142-page PDF; 52 MB of unoptimized raw DSLR images; ritual-wrong/duplicate/copyrighted photos; empty `robots.txt` + missing canonical; broken Pagy 9.4 CSS. |
| **Local Test & Docker Infra** | **C** | Native Rails & Docker build succeed, but `.dockerignore` bakes `deploy.yml.backup`, `SESSION.md`, 11 `*.backup*`/`*.tmp`, `docs/`, `scripts/oci/hunt.log`, and `test/` into the 1.07 GB image; `Dockerfile` ships `:test` gems (`capybara`/`selenium-webdriver`) and zero `.gz` assets; local `.env` is `0644`. |
| **Hetzner Production Host** | **D+** | Healthy disk (11/38 GB, 30%) and idle CPU, but **0 backups**, **6 stale kernels + `libc6` awaiting reboot**, **10,406 failed SSH attempts/24h** with no firewall (`ufw inactive`), no `fail2ban`, `PasswordAuthentication yes`, uncapped 2.0 GB `journald`, no swap, and no container memory limits. |
| **Production Apps (`desisaga` + `meetings`)** | **C-** | `desisaga-web` bloated 3.4× over 6 weeks (`255.7 MiB` → `965 MiB`), 21 live HTTP 500s/24h on the corrupt PDF image, Meta `®ion=` trap reached **96.5%** of HTTP traffic, `ahoy_visits` hit 21,944 (14,982 `/login`). `meetings` Nextcloud 35 is stable (432 MiB) but lacks mail relay, HPB, TURN, log rotation, and has broken `guests` 4.10.1 UI + `RetryNotificationsJob` cron duplicate-key error. |

---

## 2. Observed System & Infrastructure Topology

```mermaid
flowchart TD
    User["Clients (India ~160ms RTT)"] --> DNS["Namecheap DNS (No CDN/CF yet)"]
    Bots["Meta Crawler (96.5% traffic) + SSH/HTTP Scanners"] --> DNS
    DNS -->|"desisaga.com / www / meetings / myrss (A -> 2.28.69.167)"| Proxy["kamal-proxy v0.9.2 (Ports 80/443, TLS LE)"]

    subgraph Hetzner["Hetzner CX23 nbg1 (2 vCPU, 3.7 GiB RAM, 0 Swap, 38 GB Disk, ufw OFF)"]
        Proxy -->|"desisaga.com + www (301)"| Rails["desisaga-web-da21d28f (Rails 8.1.3.1, Puma WEB_CONCURRENCY=2 + SolidQueue, 965 MiB RSS)"]
        Proxy -->|"meetings.desisaga.com"| NC["nextcloud-app-1 (Nextcloud 35.0.3 + Talk 25.0.8 + guests 4.10.1, 279 MiB RSS)"]
        Proxy -.->|"myrss.desisaga.com (No route -> TLS fail)"| Dead["TLS Handshake Failure"]
        Rails --> VolRails[("desisaga_storage (21 MB): production.sqlite3 11MB+4.3MB WAL, queue 244KB+5.2MB WAL")]
        NC --> MariaDB["nextcloud-db-1 (MariaDB 10.11, 153 MiB RSS)"]
        NC --> VolNC[("nextcloud_nextcloud_data (1.2 GB)")]
        MariaDB --> VolDB[("nextcloud_db_data (245 MB)")]
        HostOS["Ubuntu 26.04.1 LTS (Kernel 7.0.0-30, reboot required, journald 2.0 GB, sshd 433 fails/hr)"]
    end

    subgraph Local["Local Workstation (Ruby 4.0.6, mise, Docker 29, gh CLI)"]
        DevRepo["/home/dilipm/Projects/desisaga (main @ 94b46e3, 11 untracked backups)"]
        DevRepo -->|"Kamal 2 -> ghcr.io/ghcr.io/dilipm1/desisaga"| Hetzner
    end
```

---

## 3. Master Findings Register (Severity-Ranked)

### Critical Findings

| ID | Area | Location / Evidence | Finding & Impact | Concrete Fix |
|---|---|---|---|---|
| **AUD-001** | Security (RCE/Tampering) | `app/controllers/basecamp_callbacks_controller.rb:1-42`, `config/routes.rb:26-27`, live `https://desisaga.com/basecamp/capture` → `400` | Unauthenticated, CSRF-disabled `GET`/`POST /basecamp/capture` writes raw `params[:token]`/`params[:code]` directly into `/rails/.env` (writable by `USER rails` due to `Dockerfile:70`) and `/rails/tmp/basecamp_token_captured.txt`. Allows arbitrary `.env` newline injection, Ruby `gsub!` backreference corruption, and disk fill. | **Delete** `app/controllers/basecamp_callbacks_controller.rb` and remove `config/routes.rb:26-27`. |
| **AUD-002** | Security (XSS) | `public/basecamp-callback.html:38-39,53,59,76,78-92` | Active DOM XSS via unescaped `.innerHTML` from URL query/hash params on `desisaga.com` with **no CSP** and 1-year `Cache-Control`. Enables authenticated admin actions (including arbitrary SQL via `/admin/blazer`), fires zero-click `GET /basecamp/capture`, and discloses local path `/home/dilipm/Projects/desisaga/.env:7`. | **Delete** `public/basecamp-callback.html` immediately. |
| **AUD-003** | Supply Chain (CVEs) | `Gemfile.lock` (`bin/bundler-audit`: **73 unique advisories**) | **4 Critical CVEs**: `activestorage 8.1.3.1` (CVE-2026-122006 file R/W), `image_processing 1.14.0` (GHSA-jm85-wxjw-3vv5 & GHSA-v99p-m5vm-fqqc RCE), `websocket-driver 0.8.2` (GHSA-pf93-24xc-xgxc). **12+ High**: `actionpack` (IP spoofing, Strong Params bypass), `activestorage` (RCE), `activesupport` (`safe_constantize` DoS), `rack 3.2.7` (CPU/mem DoS), `websocket-driver` (3× DoS), `net-ssh`, `msgpack`; plus 9 in `puma 8.0.2` and UAF/mXSS in `nokogiri 1.19.4`. | Run `bundle update` to Rails `>= 8.1.4.1`, `rack >= 3.2.9`, `puma >= 8.1.2`, `websocket-driver >= 0.9.2`, `nokogiri >= 1.19.5`, `loofah >= 2.25.3`, `rails-html-sanitizer >= 1.7.2`, `sqlite3 >= 2.10.2`, `net-ssh >= 7.3.10`; remove unused `image_processing` (or bump `>= 2.0.3`). |
| **AUD-004** | Corrupt Asset / Live 500s | `public/images/regions/sankranti-ellu-bella-karnataka.jpg`, `config/festival_images.yml:34`, `db/seeds.rb:145`, Hetzner `kamal-proxy` logs | File is **NOT a JPEG** — `file` confirms **`PDF document, version 1.5`** (7.20 MB, 142-page 1554 Italian book *Il Libro della Bella Donna*). Caused **21 live HTTP 500s (`http2: stream closed`) in 24h** and broken images across storefront/cart/admin. Also 52 MB of raw DSLR JPEGs (`thai-pongal-harvest.jpg` = 20.49 MB, `sankranti-bhogi-andhra.jpg` = 11.93 MB). | Replace corrupt PDF with authentic optimized JPEG/WebP under a **new filename** (or Propshaft asset), and resize/compress all `public/images/regions/*` to ≤150 KB (~97% reduction). |
| **AUD-005** | Broken Funnel & Mobile JS | `app/views/shared/_navbar.html.erb:42,70-71`, `app/helpers/icons_helper.rb:24`, `app/javascript/controllers/navbar_controller.js:8-9` | (1) Header Cart icon links to `coming_soon_path` instead of `cart_path`, orphaning `/cart` & `/checkout` from site navigation. (2) `IconsHelper#icon` silently discards `**` kwargs, dropping `data-navbar-target="openIcon"/"closeIcon"` and throwing Stimulus `Missing target element` on every mobile tap. | Change `_navbar.html.erb:42` to `cart_path`; rewrite `IconsHelper#icon` using `tag.svg(..., **attrs)` so Stimulus targets render and `css_class` is safely escaped. |
| **AUD-006** | Production Traffic Crises (96.5% Meta Trap + 68.3% `/login` Flood) | `app/controllers/products_controller.rb:15-17`, `app/controllers/application_controller.rb:11-13`, `public/robots.txt:1`, `app/views/layouts/application.html.erb` | (1) `ProductsController#index` echoes unvalidated `params[:category]` into `<h1>`, all 12 region filter links, and Pagy pagination, actively amplifying Meta's `®ion=` infinite loop (**96.5% of all prod traffic**, 3,757/3,893 reqs in 24h). (2) `ApplicationController#not_found` inherits `require_authentication` → **every 404 probe 302-redirects to `/login`** (reproduced live!), causing **14,982 `/login` visits (68.3% of all Ahoy visits; +2,138 in 4 days)** and growing `production.sqlite3` from 9.2 → 11 MB. | Replace `*unmatched` with `config.exceptions_app = self.routes` + unauthenticated `ErrorsController`; allowlist `ProductsController` params + 301-redirect `®` queries; populate `robots.txt` + `<link rel="canonical">`; add `Ahoy::Store#exclude?`, `ahoy_visits(started_at)` index, `dependent: :delete_all`, and 90-day recurring purge. |
| **AUD-007** | Panchang Correctness & TZ | `data/festivals_generated_2026_2030.json:50,53,109,163-164,200,217,237,273`, `config/application.rb:24` | **9+ festival dates in 2027–2030 are off by an entire lunar month** (2028 Navratri & Dussehra fall *after* Diwali; 2027/2028 Janmashtami falls *after* Ganesh Chaturthi; 2028 Onam precedes Chingam; 2027/2030 Shivratri & 2029 Rama Navami off by ~1 month). Plus `config.time_zone` is unset (UTC), making countdowns off by 1 day between **00:00–05:30 IST daily**. | Set `config.time_zone = "Asia/Kolkata"`; regenerate and invariant-test all 2026–2030 festival dates; fix 9 `hamper_slug` mismatches and 4 missing regions. |
| **AUD-008** | Container Image Leak | `.dockerignore:1-51`, `Dockerfile:27,48` (verified via local `docker build`) | `.dockerignore:43` (`/config/deploy*.yml`) fails to exclude `config/deploy.yml.backup`; image also includes `SESSION.md` (historical default admin password `:325`, OCI key fingerprint `:253`), 11 `*.backup*`/`*.tmp` files, `scripts/oci/hunt.log`, `docs/`, `okf/`, `scripts/`, `specs/`, and `test/`. `Dockerfile:27` omits `:test` from `BUNDLE_WITHOUT`, shipping `capybara`/`selenium-webdriver` in production. | Delete untracked `*.backup*`/`*.tmp` files; harden `.dockerignore`; change `Dockerfile:27` to `BUNDLE_WITHOUT="development:test"`. |
| **AUD-009** | Prod Host DR & Security | Hetzner `2.28.69.167` (live SSH inspection) | **Zero backups** anywhere (SQLite + Nextcloud 1.2 GB + MariaDB 245 MB single point of failure); **6 security kernels (`7.0.0-31`..`44`) + `libc6` awaiting reboot** (`*** System restart required ***`); **10,406 failed SSH auth attempts/24h** (55,281/7d) with `ufw inactive`, no `fail2ban`, `PasswordAuthentication yes`, `X11Forwarding yes`, uncapped 2.0 GB `journald`, **0 swap**, and **0 container memory limits**. | Automate encrypted off-site backups (SQLite `.backup` + `mariadb-dump` + Nextcloud data); enable UFW + `fail2ban` + disable SSH `PasswordAuthentication`/`X11Forwarding`; cap `journald` `500M`; add 2 GB swapfile + container memory limits; schedule kernel reboot. |

### High Findings

| ID | Area | Location / Evidence | Finding & Impact | Concrete Fix |
|---|---|---|---|---|
| **AUD-010** | Security (Blazer RW) | `config/blazer.yml:6`, `app/controllers/application_controller.rb:17-19` | Blazer opens `production.sqlite3` in **read-write mode** (full access to `users`, `sessions`, `VACUUM INTO`, `ATTACH DATABASE` to queue/cache DBs) with no query timeout. Also signed-in non-admins get bounced to `/login` instead of `root_path`/403. | Enforce SQLite read-only mode (`mode=ro` / `PRAGMA query_only=ON`) or isolate analytics DB; add route-level admin constraint on `/admin/blazer`; make `require_blazer_access` private. |
| **AUD-011** | Security (Auth & Mailer) | `app/controllers/passwords_controller.rb:20-34`, `app/controllers/sessions_controller.rb:3,9`, `app/models/user.rb:1-14`, `app/controllers/concerns/authentication.rb:32-55`, `config/environments/production.rb:61-70`, `app/mailers/application_mailer.rb:2` | (1) Blank password reset (`""`) succeeds & logs out sessions; `User` has zero email/password/role validations and hardcoded `ADMIN_EMAIL` bypass in `admin?`. (2) `SessionsController#create` crashes (500 `ArgumentError`) on empty/array params; IP-only rate limit breaks behind Cloudflare. (3) 20-year non-expiring sessions, no `reset_session` on login (session fixation), full URL saved on non-GET `return_to`. (4) `production.rb:61` omits `protocol: "https"` (cleartext `http://` reset links), SMTP unconfigured, sender is `from@example.com`. | Add `User` validations (min 12-char password, role-only `admin?`); reject blank passwords & add per-email rate limits + scalar param guards; add `reset_session` + 14-day `SESSION_TTL` + `includes(:user)`; configure 587 STARTTLS SMTP + `protocol: "https"` + real sender. |
| **AUD-012** | Security (CSP & XSS) | `config/initializers/content_security_policy.rb`, `app/helpers/application_helper.rb:5,16`, `products/index.html.erb:22`, `products/show.html.erb:9`, `shared/_product_card.html.erb:5` | No `Content-Security-Policy` header emitted on `desisaga.com`; `format_price` calls `.html_safe` on arbitrary `currency.to_s`; inline `onchange`/`onerror` handlers block strict CSP. | Remove `.html_safe` from `format_price` (use plain UTF-8 `"₹"`); move inline `onchange`/`onerror` to Stimulus; enable CSP (`SecureRandom.base64(16)` nonces) starting in `report_only`. |
| **AUD-013** | Security (Seeds & Secrets) | `db/seeds.rb:327-332`, `.kamal/secrets:9,13`, local `.env` (`0644`) | `db/seeds.rb:331` has a hardcoded fallback admin password in git; `.kamal/secrets:9` `cut -d= -f2` truncates passwords containing `=`; local `.env` is world-readable (`0644`); `db/seeds.rb` uses `find_or_create_by!` so product/Blazer query fixes never propagate on re-seed. | Fail fast in production if `ADMIN_PASSWORD` is unset; fix `.kamal/secrets` to `cut -d= -f2-`; `chmod 600 .env`; make `db/seeds.rb` idempotently update Blazer queries and admin role. |
| **AUD-014** | Security (Cloudflare B1 Blocker) | `config/environments/production.rb:83-89`, `config/deploy.yml:18-22` | Missing `proxy: forward_headers: true` in `deploy.yml` and missing Cloudflare `trusted_proxies` in `production.rb`. Flipping DNS to Cloudflare (gate B1) will collapse `request.remote_ip` to Cloudflare PoP IPs, letting 1 attacker lock out all Indian users via `rate_limit`. | Add `forward_headers: true` in `deploy.yml` + Cloudflare CIDRs in `trusted_proxies` (and firewall 80/443 to Cloudflare IPs) before activating B1. |
| **AUD-015** | Performance (N+1, Disk I/O, Eigenclass, Assets) | `application_controller.rb:26-40`, `product.rb:50-63`, `panchang_calculator.rb:113-116`, `Dockerfile:55`, `app/assets/stylesheets/application.css` | (1) Unmemoized `cart_items` runs **3×N queries on `/cart`** and **4×N on `/checkout`**. (2) `Product#primary_image` reads+parses YAML from disk per call. (3) `PanchangCalculator.next_festival` allocates a singleton class on every homepage request (busting Ruby inline caches). (4) 66 prod assets have **0 `.gz`/`.br` files** (204 KB raw vs ~60 KB gzip). (5) Empty `app/assets/stylesheets/application.css` adds an extra render-blocking HTTP request per page load. | Batch-load & memoize `@cart_items`; delegate `Product#primary_image` to memoized `FestivalImagesHelper`; remove `def festival_struct.*` eigenclass allocation; `gzip -9 -k` in Dockerfile; delete empty `application.css`. |
| **AUD-016** | Reliability (RAM Bloat & Deploy OOM Risk) | Hetzner `desisaga-web` (`965 MiB` live vs `255.7 MiB` fresh boot), `config/deploy.yml:39,42`, `nextcloud` Docker logs | `desisaga-web` (`WEB_CONCURRENCY: 2` + `SOLID_QUEUE_IN_PUMA: true`) grew **3.4× in RSS** over 6 weeks (`255.7 → 965 MiB`). On a 3.7 GiB no-swap host shared with Nextcloud (432 MiB), a Kamal zero-downtime deploy launches a second container simultaneously (~3.0+ GiB total), risking OOM kill. Nextcloud containers also have unbounded `json-file` logs (`LogOpts={}`). | Drop `WEB_CONCURRENCY: 1` (saves ~300–450 MiB), add `retain_containers: 2`, set Docker log rotation in `/etc/docker/daemon.json` (`10m` × 3), add 2 GB host swap. |
| **AUD-017** | Correctness (Cart, Product, Helper, Pagy) | `cart_items_controller.rb:5,19-27`, `product.rb:27,75-78`, `products_controller.rb:15-21`, `festival_images_helper.rb:4-5`, `db/schema.rb:141-160` | (1) `CartItemsController#update` allows arbitrary session key injection (`CookieOverflow` 500) & unbounded quantity; `create` ignores `in_stock?`. (2) `Product#price_in_rupees=` raises HTTP 500 `ArgumentError` on non-numeric input. (3) `ProductsController` crashes (500 `Pagy::VariableError`) on `?page=0`/`abc` and drops `@selected_*` on overflow rescue. (4) `FestivalImagesHelper#festival_image_for` raises `NoMethodError` (`self.class`). (5) `products` table has zero `NOT NULL` or `DEFAULT` DB constraints. | Validate product existence, `in_stock?`, and `MAX_ITEM_QUANTITY=99`; rescue `ArgumentError` in `price_in_rupees=`; rescue `Pagy::VariableError`; fix `FestivalImagesHelper.image_for`; add schema hardening migration. |
| **AUD-018** | Broken CI & Test Gaps | `.github/workflows/ci.yml:96-130`, `db/seeds.rb` (24 RuboCop offenses), `test/` | `bin/rails test:system` crashes immediately (`LoadError: cannot load such file -- test/system`, Minitest 6.0.6 + missing Chrome), failing CI on every push. `bin/rubocop` fails with 24 offenses in `db/seeds.rb`. `bin/brakeman` exits 5 due to `--ensure-latest` (8.0.6 vs 8.1.1). Zero tests for `Product`, `Admin::ProductsController` CRUD, non-admin authz, `Cart`/`Checkout`, `PanchangCalculator`, 404s, `www` redirect. | Disable/implement `system-test` in `ci.yml`; fix 24 RuboCop offenses; update `brakeman` gem; add full test suite for untested models/controllers/Panchang/404s. |
| **AUD-019** | Broken / Misleading Images & Views | `public/images/regions/{vaisakhi-punjab-harvest,puthandu-tamil-new-year,sankranti-kanuma-telangana,maghi-lohri-hamper,vishu-kerala-kani}.jpg`, `pages/home.html.erb:22`, `pages/about.html.erb:4`, `passwords/{new,edit}.html.erb`, `tailwind/application.css:113-127`, `production.rb:19` | (1) `vaisakhi-punjab-harvest.jpg` & `puthandu-tamil-new-year.jpg` are **byte-identical Assamese Bihu photos** (EXIF: Nagaon, Assam); `sankranti-kanuma-telangana.jpg` is Bathukamma; `maghi-lohri-hamper.jpg` is a copyrighted IANS news photo with GPS EXIF; `vishu-kerala-kani.jpg` has photographer watermark. (2) Hero `<h1>` (`text-6xl md:text-5xl lg:text-4xl`) shrinks on desktop. (3) `about.html.erb:4` discloses `"Live at desisaga.com on Hetzner CX23."` (4) `passwords/{new,edit}` are unstyled light-mode scaffolds clipped behind navbar. (5) Pagy CSS targets Pagy ≤7 (`.pagy-nav`) instead of Pagy 9.4 (`.pagy.nav`) + invalid nested `<nav>`. (6) `production.rb:19` caches unfingerprinted `public/` files (`robots.txt`, images) for 1 year. | Replace mismatched/copyrighted images with clean WebP/JPEG; fix hero `<h1>`, `about.html.erb`, password views, Pagy 9.4 CSS, and lower `public_file_server.headers` to `max-age=3600`. |
| **AUD-020** | EPIC-6 Schema Conflict & Blazer SQL | `db/schema.rb:112-139,162-176`, `app/models/product_recordable.rb:1-4`, `db/seeds.rb:337-455` | (1) Unused EPIC-6 `product_recordables` has `UNIQUE(slug)` — making immutable versioning (DS-603) impossible. (2) All 8 Blazer SQL queries group in UTC (ignoring `"Mumbai"` TZ), full-scan `ahoy_visits`, include ~98% bot noise, Query #1 mislabels total visits as unique visitors, Query #5 runs 4 scans & counts raw events instead of unique visits. | Decide EPIC-6 disposition (drop unique slug on `product_recordables` or drop unused tables); rewrite all 8 Blazer queries with IST offset, `/login`/`®ion=` exclusions, and single-scan CTE funnel. |

### Medium, Low & Info Summary Register

| ID | Severity | Area | Summary |
|---|---|---|---|
| **AUD-021** | **Medium** | `config/deploy.yml:5,25-27` | Double registry prefix (`image: ghcr.io/dilipm1/desisaga` + `registry: server: ghcr.io`) produces live image tag `ghcr.io/ghcr.io/dilipm1/desisaga:<sha>` on Hetzner. Change `image:` to `dilipm1/desisaga`. |
| **AUD-022** | **Medium** | `app/assets/tailwind/application.css:1,89-93,12` | (1) Tailwind v4 scanned `SESSION.md` and compiled broken rules `.bg-[$marigold]` / `.text-[$ss]` into production CSS (restrict `@source`). (2) `.reveal { opacity: 0 }` hides page content permanently if JS fails. (3) `text-kumkum` fails WCAG AA contrast (~2.5:1) on dark surfaces. |
| **AUD-023** | **Medium** | `_floating_rangoli.html.erb:2-12`, `_diya_background.html.erb:3`, `_animated_diya.html.erb:4,24` | `rand` and `SecureRandom.hex` on every request bust HTTP ETags / 304 caching on `/`; `_animated_diya` emits duplicate `id="diyaBase"` on `/cart` and `/checkout/success`; SMIL animations ignore `prefers-reduced-motion`. |
| **AUD-024** | **Medium** | `config/queue.yml:3,9`, `config/cable.yml:16`, `app/jobs/application_job.rb`, `app/channels/application_cable/connection.rb` | Solid Queue polls SQLite every 1s (5.2 MB WAL on 244 KB DB); Solid Cable polls every 0.1s with zero channels; `ApplicationJob` has `retry_on`/`discard_on` commented out; `ApplicationCable::Connection` queries `id IS NULL` on anon probes & misuses `Current.session`. |
| **AUD-025** | **Medium** | `config/routes.rb:2-5,7,10`, `config/puma.rb:38`, `config/environments/production.rb:34` | `www` root redirect drops query strings (`?utm_*`); `resource :session` / `resources :passwords` expose missing actions; `config/puma.rb:38` treats `"false"` as truthy for `SOLID_QUEUE_IN_PUMA`; `ssl_options` `/up` exclusion is commented out. |
| **AUD-026** | **Medium** | `scripts/basecamp-sync.mjs`, `scripts/oci/grab-arm.sh`, `hunt-status.sh` | `basecamp-sync.mjs` recreates completed todos (`?completed=true` missing), lacks pagination & `package.json` (`npm run` broken); `grab-arm.sh` ignores `$PROFILE`, omits `--force` on route-table update, lacks 80/443 security-list rules, exits 0 on empty IP, clobbers `$_`. |
| **AUD-027** | **Medium** | `meetings.desisaga.com` (Nextcloud 35) | Upstream `guests` 4.10.1 Vue watcher loop still unpatched; no mail transport (port 587 relay needed); `RetryNotificationsJob` duplicate-key error still fires in cron; 2 failing MariaDB setup checks; no HPB/TURN/notify_push; 2FA not enforced; `X-Powered-By: PHP/8.5.13` & `Server: Apache/2.4.71` headers exposed. |
| **AUD-028** | **Medium** | DNS (`desisaga.com`, `myrss.desisaga.com`) | No Cloudflare CDN (160 ms RTT from India); no `DMARC` record; no `CAA` record; `myrss.desisaga.com` has a dangling `A` record (`2.28.69.167`) with no `kamal-proxy` route (TLS handshake failure). |
| **AUD-029** | **Medium** | `test/integration/e2e_full_regression_test.rb`, `test/controllers/*` | Flaky Blazer separate-SQLite connection under parallel tests; live `Date.current` breaks after 2030; `User.take` non-deterministic; `products.yml` fixtures lack `region`/`images`/`ritual_contents`. |
| **AUD-030** | **Low** | Brand, A11y & Hygiene | Stock red-circle `favicon.ico`/`icon.png`/`icon.svg`; off-brand `public/{400,404,406,422,500}.html` exposing `"check the logs"`; fake `<span>` links in `_footer.html.erb:32-34`; duplicate flash alerts in `sessions/new`; duplicate `ganesh_idol.jpg`/`rama_ravana_vijay.jpg` in both `public/images/` and `app/assets/images/`; dead `pwa/*`, `config/initializers/assets.rb`, `config/bundler-audit.yml` dummy CVE; `product.region.humanize` prints `"Tamil-nadu"`; `.gitignore` misses `!.env.example`, `*.backup*`, `*.tmp`, `scripts/oci/config`; `.mise.toml` omits `ruby = "4.0.6"`. |

---

## 4. Automated Security, Quality & Test Baseline (2026-12-09)

| Tool / Check | Command | Exit | Observed Result |
|---|---|---:|---|
| **Brakeman (wrapper)** | `bin/brakeman --no-pager --summary` | `5` | Exited 5 due to `ARGV.unshift("--ensure-latest")` (`8.0.6` vs `8.1.1`) |
| **Brakeman (direct)** | `bundle exec brakeman --no-pager` | `0` | 11 controllers, 11 models, 30 templates, **0 warnings, 0 errors** (0.87s) |
| **Bundler Audit** | `bin/bundler-audit check --update` | `1` | **186 advisory blocks → 73 unique advisories** (4 Critical, 12+ High) |
| **Importmap Audit** | `bin/importmap audit` | `0` | **0 vulnerable JS packages** |
| **RuboCop** | `bin/rubocop --format simple` | `1` | **73 files inspected, 24 offenses** (all `Layout/SpaceInsideArrayLiteralBrackets` in `db/seeds.rb`, 12 autocorrectable) |
| **Rails Test Suite** | `bin/rails test` | `0` | **20 runs, 113 assertions, 0 failures, 0 errors, 0 skips** (4.21s) |
| **Test Seed Replant** | `RAILS_ENV=test bin/rails db:seed:replant` | `0` | 25 products + 1 admin + 8 Blazer queries seeded cleanly |
| **System Tests** | `bin/rails test:system` | `1` | **FAILED** — `LoadError: cannot load such file -- /home/dilipm/Projects/desisaga/test/system` (Minitest 6.0.6 + missing dir/files; breaks CI `system-test` job) |
| **Migrations Status** | `bin/rails db:migrate:status` | `0` | All 11 migrations `up` on `storage/development.sqlite3` |
| **SQLite Integrity** | `PRAGMA integrity_check` (`dev` & `test`) | `0` | `journal_mode = wal`, `integrity_check = ok` on both local DBs |

### Unique Gem CVEs Summary (`bin/bundler-audit`)

| Gem & Locked Version | Advisory Count | Max Severity | Minimum Fixed Version |
|---|---:|---|---|
| `activestorage 8.1.3.1` | 7 | **Critical** (`CVE-2026-122006`) + High RCE | `>= 8.1.4.1` |
| `image_processing 1.14.0` | 2 | **Critical** (2× RCE) | `>= 2.0.3` (or remove unused) |
| `websocket-driver 0.8.2` | 4 | **Critical** + 3× High | `>= 0.9.2` |
| `actionpack 8.1.3.1` | 7 | **High** (IP spoofing, Strong Params bypass) | `>= 8.1.4.1` |
| `activesupport 8.1.3.1` | 2 | **High** (`safe_constantize` DoS) | `>= 8.1.4.1` |
| `rack 3.2.7` | 7 | **High** (2× multipart CPU/mem DoS) | `>= 3.2.9` |
| `net-ssh 7.3.3` | 9 | **High** (3× High + 5× Unknown) | `>= 7.3.10` / `>= 8.1.2` |
| `msgpack 1.8.4` | 1 | **High** (JRuby OOM) | `>= 1.8.7` |
| `puma 8.0.2` | 9 | Unknown (SSL/reactor/DoS) | `>= 8.0.4` / `>= 8.1.2` |
| `nokogiri 1.19.4` | 3 | Unknown (UAF, mXSS) + Low | `>= 1.19.5` |
| `loofah 2.25.2` | 6 | Medium (mXSS, SVG/URI bypass) | `>= 2.25.3` |
| `addressable 2.9.0` | 7 | Medium (ReDoS, URI normalization) | `>= 2.9.1` |
| `actionview 8.1.3.1` | 4 | Medium (4× XSS helpers) | `>= 8.1.4.1` |
| `rails-html-sanitizer 1.7.1` | 2 | Medium (ReDoS, concurrent XSS) | `>= 1.7.2` |
| `sqlite3 2.9.6` | 1 | Medium (4 GiB truncation) | `>= 2.10.2` |
| `crass 1.0.7` | 1 | Unknown (CSS sanitizer bypass) | `>= 1.0.8` |
| `actionmailbox 8.1.3.1` | 1 | Low (Mailgun replay) | `>= 8.1.4.1` |

---

## 5. Local Test & Ephemeral Production-Mirror Deployment Verification

### 5.1 Local Environment & Secret Hygiene
- **Toolchain**: Ruby `4.0.6 +PRISM` (via `mise`), Docker `29.x`, `gh` CLI authenticated (`dilipm1`: `repo`, `gist`, `write:packages`, `workflow`), `~/nextcloud/docker-compose.yml` matches production byte-for-byte (872 B).
- **Systemd user service**: `desisaga-hunt.service` is **not installed/active** (contrary to `AGENTS.md:277` & `SESSION.md:236`).
- **Git working tree**: Clean `HEAD` at `94b46e3`, with local edits in `AGENTS.md`, `grooming.md`, deleted `tmp/pids/server.pid`, and **12 untracked files** (`config/deploy.yml.backup`, 4× `config/festival_images.yml.backup*`, 5× `db/seeds.rb.backup*`, `db/seeds.rb.tmp`, `docs/plans/freshrss-myrss-desisaga-com.md`).
- **Secret file permissions** (values not read/printed):
  - `config/master.key` (`0600` ✅), `~/nextcloud/.env` (`0600` ✅), `~/.oci/config` (`0600` ✅), `~/.oci/oci_api_key.pem` (`0600` ✅)
  - **`.env` (`0644` ⚠️ — world-readable, should be `0600`)**; `.env` & `master.key` properly untracked by git (`git ls-files` verified).

### 5.2 Ephemeral Native Rails Smoke Test (`127.0.0.1:3009`, Torn Down After Check)

| Endpoint | HTTP | Latency | Size / Redirect | Audit Note |
|---|---:|---:|---|---|
| `GET /up` | `200` | 3.1 ms | 73 B | Healthy |
| `GET /` | `200` | 68.0 ms | 78.8 KB | Sets 3 cookies (`ahoy_visitor`, `ahoy_visit` without `HttpOnly`, session) |
| `GET /about` | `200` | 6.3 ms | 14.8 KB | Leaks `"Hetzner CX23"` |
| `GET /coming-soon` | `200` | 6.0 ms | 15.0 KB | Currently hijacks header Cart icon! |
| `GET /products` | `200` | 19.2 ms | 40.8 KB | Healthy |
| `GET /products?category=Diwali&region=tamil-nadu` | `200` | 31.1 ms | 23.2 KB | Healthy |
| `GET /products?sort=price.desc` | `200` | 30.7 ms | 41.7 KB | Healthy |
| `GET /products/diwali-delight-hamper` | `200` | 18.5 ms | 21.4 KB | Healthy |
| `GET /cart` | `200` | 9.8 ms | 21.6 KB | Unreachable from navbar |
| `GET /checkout` | `302` | 4.4 ms | `→ /products` | Empty-cart guard works |
| `GET /login` | `200` | 23.2 ms | 16.1 KB | Healthy |
| `GET /admin/products` | `302` | 7.1 ms | `→ /login` | Auth gate works |
| `GET /admin/blazer` | `302` | 6.7 ms | `→ /login` | Auth gate works |
| `GET /basecamp/capture` | `400` | 10.0 ms | 98 B | **Exposed unauth `.env` writer** |
| `GET /robots.txt` | `200` | 0.9 ms | 99 B | Comment-only (empty) |
| `GET /nonexistent-404-probe` | **`302`** | 8.0 ms | **`→ /login`** | **BUG CONFIRMED (AUD-006)** |

### 5.3 Ephemeral Production-Mirror Docker Build & Container Check (Cleaned Up After Check)
- **Build**: `docker build -t desisaga-audit-test:local .` succeeded in **172s**; image size **1,073,709,619 bytes (1.07 GB)**; non-root runtime user `uid=1000(rails)` ✅.
- **Image hygiene leaks confirmed inside `/rails`**:
  - 11 backup/temp files (`config/deploy.yml.backup`, `config/festival_images.yml.backup{,2,3,4}`, `db/seeds.rb.backup{,3,4,5,6}`, `db/seeds.rb.tmp`)
  - `/rails/scripts/oci/hunt.log`, `/rails/docs`, `/rails/okf`, `/rails/scripts`, `/rails/specs`, `/rails/test`, `/rails/SESSION.md`
  - `.env`, `config/master.key`, and `*.sqlite3` were properly excluded ✅.
- **Assets inside container**: `66` files in `/rails/public/assets`, **`0` `.gz`**, **`0` `.br`** (largest: `blazer/ace/ace.js` 907 KB, `mapkick.bundle.js` 833 KB, `moment-timezone.js` 740 KB, `rama_ravana_vijay.jpg` 614 KB, `trix.js` 526 KB, `ganesh_idol.jpg` 428 KB).
- **Live container boot (`127.0.0.1:3080`, `WEB_CONCURRENCY=2`, `SOLID_QUEUE_IN_PUMA=true`)**:
  - Idle RSS after boot: **255.7 MiB** (62 PIDs); after HTTP probes: **280 MiB** (64 PIDs) — contrasting sharply with **965 MiB** RSS on the 6-week-old production container (**3.4× memory growth**).
  - Host allowlist verified: `localhost` → `403`, `/up` → `200` (4.7 ms), `/` with `Host: desisaga.com` + `X-Forwarded-Proto: https` → `200` (73 ms, HSTS `63072000; includeSubDomains`, NO CSP).
  - `/nonexistent-404-probe` → **`302 → https://desisaga.com/login`** (100% reproduced in prod mode).
  - `/assets/tailwind-a931ab8f.css` → `53,612 B`, `Vary: Accept-Encoding`, **NO `Content-Encoding`**.

---

## 6. Hetzner Production Audit & Delta vs 2026-12-05

Host: `ubuntu-4gb-nbg1-2` (`2.28.69.167`, Hetzner CX23 `nbg1`, 2× AMD EPYC-Rome vCPU, 3.7 GiB RAM, 0 B swap, 38 GB disk, Ubuntu 26.04.1 LTS, Kernel `7.0.0-30-generic`, uptime **98 days**).

### 6.1 Metrics Delta (2026-12-05 → 2026-12-09)

| Signal | 2026-12-05 Audit | 2026-12-09 Live Audit | Trend / Verdict |
|---|---|---|---|
| **Disk used (`/dev/sda1`)** | 11 GB / 38 GB (30%, 26 GB free) | **11 GB / 38 GB (30%, 26 GB free)**, inodes 11% | Stable |
| **Host RAM / Swap** | 2.0 / 3.7 GiB (no swap) | **2.0 / 3.7 GiB (1.7 GiB avail, 0 B swap)** | Stable, no OOM safety net |
| **`desisaga-web` RSS / PIDs** | 949.6 MiB (24.9%) | **965.0 MiB (25.3%), 71 PIDs** (Up 6 weeks) | **+15.4 MiB in 4d; 3.4× fresh boot** |
| **`meetings` RSS (`app` + `db`)** | 471.5 MiB (299.2 + 172.3) | **431.8 MiB (278.8 + 153.0)** (Up 13 days) | Slightly lower |
| **`kamal-proxy` RSS** | 29.25 MiB | **22.66 MiB** (Up 3 months) | Healthy |
| **SQLite `production.sqlite3`** | 9.2 MB (+4.3 MB WAL) | **11.0 MB (+4.3 MB WAL = 15.3 MB)** | **+1.8 MB in 4 days (~13.5 MB/mo)** |
| **SQLite `production_queue.sqlite3`** | 244 KB (+5.1 MB WAL) | **244 KB (+5.2 MB WAL)**, 0 failed, 4 workers | High idle WAL churn |
| **`ahoy_visits` (Total / `/login`)** | 19,731 / 12,844 (65.1%) | **21,944 / 14,982 (68.3%)** (+2,213 total, +2,138 `/login` in 4d) | **96.6% of new visits are `/login` noise** |
| **Meta `®ion=` crawl trap share** | ~67–76% of HTTP traffic | **96.5% of 24h HTTP traffic** (3,757 / 3,893 reqs) | **Worsening severely** |
| **Live HTTP 500s (24h)** | 0 reported | **21× HTTP 500** (`sankranti-ellu-bella-karnataka.jpg`, `http2: stream closed`) | **Active regression (corrupt PDF)** |
| **SSH brute-force rate** | ~337/hr | **10,406 / 24h (~433/hr)**, **55,281 / 7d** | **+28% higher; no fail2ban/ufw** |
| **OS Pending Updates / Reboot** | Not audited | **52 packages upgradable; 6 kernels + `libc6` require reboot** | **High security patch debt** |
| **`journald` Disk Usage** | 2.0 GB (uncapped) | **2.0 GB (still uncapped)** | Gate A2 still open |

### 6.2 Production Containers & Drift
- Running `desisaga` container: `desisaga-web-da21d28f...` (deployed `2026-10-20`, matches latest code commit `da21d28`; subsequent 4 commits were docs-only). Image tag shows double registry prefix `ghcr.io/ghcr.io/dilipm1/desisaga:da21d28f...`.
- 5 exited rollback containers still present (`0770623`, `4f46fcf`, `bbe65bc`, `85c0d28`, `9a14c02`); total Docker image disk = **4.862 GB** (13.1 MB reclaimable `alpine:latest`).
- **Container guardrails**: ALL 4 running containers have `MemLimit=0`, `NanoCpus=0`, `Health=none`, `RestartCount=0`, `OOMKilled=False`. `desisaga-web` & `kamal-proxy` cap logs at `max-size: 10m`, whereas `nextcloud-app-1` & `nextcloud-db-1` have `LogOpts={}` (unbounded) and `/etc/docker/daemon.json` does not exist.
- **Database counts (`production.sqlite3`)**: `products = 25`, `users = 1`, `sessions = 4`, `buckets = 0`, `recordings = 0`, `product_recordables = 0`, `ahoy_visits = 21,944` (`4,547` in last 7d), `ahoy_events = 705`, `blazer_queries = 8`, `blazer_audits = 29`.

### 6.3 `meetings.desisaga.com` (Nextcloud 35.0.3 + Talk 25.0.8 + MariaDB 10.11)
- `occ status`: installed, `35.0.3.2`, maintenance off, `needsDbUpgrade: false`. 1 user (`admin: dilipm`), 0 guests.
- `occ setupchecks` findings:
  - **Error**: No High-performance backend (Talk limited to 2–3 participants).
  - **Warnings**: 2 failing MariaDB database checks; `notify_push` not installed.
  - **Info**: No mail server configured (`mail_smtpmode` unset); DB used for transactional file locking (no Redis); 2FA available but not enforced; AppAPI deploy daemon unset; forwarded-for header notice; 4 log warnings since Dec 1.
- `nextcloud.log`: Still logging `SQLSTATE[23000]: 1062 Duplicate entry 'OCA\Talk\BackgroundJob\RetryNotificationsJob'` on cron (`*/5 * * * *` via `/etc/cron.d/nextcloud`), plus 2 failed `admin` login attempts from `36.255.87.247` (`Session token credentials are invalid`).
- MariaDB (`13.88 MB` nextcloud schema, `innodb_buffer_pool_size = 128 MiB`, `Threads_connected = 1`, `Max_used_connections = 24 / 151`, `Slow_queries = 0`).

### 6.4 External DNS, TLS & Latency Probes (From India Workstation)
- **DNS**: All 4 hostnames (`desisaga.com`, `www`, `meetings`, `myrss`) point directly to `2.28.69.167` via Namecheap NS (`dns1/dns2.registrar-servers.com`). MX points to Namecheap email forwarding (`eforward1..5`) + SPF `~all`. **No `DMARC`, no `CAA`, no IPv6 (`AAAA`), no Cloudflare proxy.**
- **TLS**:
  - `desisaga.com` — Let's Encrypt `YE2`, valid until **2027-01-29** ✅ (51 days left; auto-renewed by `kamal-proxy`)
  - `www.desisaga.com` — Let's Encrypt `YE2`, valid until **2027-01-29** ✅
  - `meetings.desisaga.com` — Let's Encrypt `YE1`, valid until **2027-02-23** ✅
  - `myrss.desisaga.com` — **TLS handshake failed** (DNS A record active, no `kamal-proxy` route)
- **Latency & Headers**:
  - Cold `https://desisaga.com/`: TCP `160 ms` + TLS `319 ms` + TTFB `495 ms` + Total `629 ms` (app `X-Runtime: 12.6 ms`).
  - `http://desisaga.com/` → `301 https://desisaga.com/`; `https://www.desisaga.com/products` → `301 https://desisaga.com/products`.
  - `desisaga.com` sends HSTS (`2 yr`), `X-Frame-Options: SAMEORIGIN`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin` — **missing `Content-Security-Policy` and `Permissions-Policy`**.
  - `meetings.desisaga.com` sends strict CSP + HSTS (`180d`) + `X-Robots-Tag: noindex, nofollow` + gzip, but leaks `Server: Apache/2.4.71 (Debian)` and `X-Powered-By: PHP/8.5.13`.

### 6.5 Pre-Deploy Gate Status (Item 0 in `AGENTS.md`)

| Gate | Status (2026-12-09) | Notes |
|---|---|---|
| **A1** (Delete `nextcloud:28-apache`) | ✅ Done (Dec 5) | Disk at 30% (26 GB free) |
| **A2** (`journald` `SystemMaxUse=500M`) | ❌ Open | Still 2.0 GB uncapped |
| **B1** (Cloudflare CDN) | ❌ Open | **New prerequisite**: add `forward_headers: true` (`deploy.yml`) + Cloudflare `trusted_proxies` (`production.rb`) first! |
| **B2** (Precompress assets) | ❌ Open | Confirmed 0 `.gz` in prod & local Docker build |
| **B3** (`fail2ban` + SSH hardening) | ❌ Open | Brute force climbed to 433/hr; add `ufw` + `PasswordAuthentication no` too |
| **B4** (Nextcloud frontend weight) | ⏳ Accepted / B1 | Unchanged |
| **B5** (`robots.txt` + canonical + trap fix) | ❌ Open | Trap grew from 76% → **96.5%**; code root cause in `ProductsController#index` now identified |
| **B6** (Nextcloud & Rails SMTP on 587) | ❌ Open | Still unconfigured on both Nextcloud and Rails |
| **B7** (Ahoy hygiene + 90d retention) | ❌ Open | Code root cause (`not_found` → `/login` 302) now identified; `ahoy_visits` at 21,944 |

---

## 7. Specification & Documentation Drift Summary

| Document | Drift Found |
|---|---|
| `specs/openapi.yaml` & `specs/README.md` | 100% obsolete pre-Rails Next.js era (references `desisaga.vercel.app`, `data/products.json`, `localStorage` cart, 6 non-existent `/api/*` JSON routes, `npm i -D openapi-typescript`). |
| `data/backlog.json` & `okf/product-backlog.md` | Marks `DS-601a` as `backlog` (tables/models already exist in `db/schema.rb` & `app/models/`); states 23 hampers (actual: 25); references dead `npm run sync:basecamp`; still says "until host chosen"; omits Ahoy/Blazer; marks `DS-305` done with "order summary" AC that isn't rendered. |
| `okf/technical-architecture.md` | Self-contradicts deploy state (says `deploy.yml` is placeholder while reporting live `2.28.69.167` metrics); cites Traefik instead of `kamal-proxy`; says dev has 4 SQLite DBs (actual: 1); pre-reclaim 34% disk figure; claims no `Bucket`/`Recording` models exist. |
| `AGENTS.md` & `grooming.md` | Says navbar cart links to `/cart` (actual: `/coming-soon`); says Puma `8.1.3` (actual: `8.0.2`); says 12 runs/48 assertions (actual: 20/113); claims OWASP A01–A07 "all verified secure"; says 23 hampers (actual: 25); omits `/admin/blazer`, `/about`, `/coming-soon`, `/basecamp/capture`; says `desisaga-hunt` systemd is active (unit not found). |
| `docs/test-reports/2026-09-20-e2e-regression-analytics-report.md` | Claims automated test coverage for rate limiting, all 8 seeded Blazer queries (showing Postgres `->>` syntax), and regional Panchang variants — none of which exist in `test/`. |

---

## 8. Prioritized Remediation Roadmap

1. **P0 — Immediate Security & Outage Hotfix (Ship First)**
   - Delete `app/controllers/basecamp_callbacks_controller.rb`, `public/basecamp-callback.html`, and `config/routes.rb:26-27` (`AUD-001`, `AUD-002`).
   - Run `bundle update` to patch the 73 gem CVEs (`AUD-003`) and remove unused `image_processing`.
   - Fix `public/images/regions/sankranti-ellu-bella-karnataka.jpg` (corrupt PDF causing live 500s) and optimize/replace the 52 MB regional images (`AUD-004`, `AUD-019`).
   - Fix `_navbar.html.erb:42` Cart link and `IconsHelper#icon` kwargs (`AUD-005`).
   - Delete 11 untracked `*.backup*`/`*.tmp` files, harden `.dockerignore`, `chmod 600 .env`, fix `db/seeds.rb` password fallback (`AUD-008`, `AUD-013`).
2. **P1 — Stop Traffic Floods + Clear Hetzner Pre-Deploy Gate**
   - Fix `ProductsController#index` allowlisting/`®` redirect + `public/robots.txt` + `<link rel="canonical">` (`AUD-006`, B5).
   - Replace `*unmatched` with `ErrorsController` (`exceptions_app`) + `Ahoy::Store#exclude?` + `started_at`/`time` indexes + 90-day recurring purge + clean IST Blazer SQL (`AUD-006`, `AUD-020`, B7).
   - Add `forward_headers: true` (`deploy.yml`) + Cloudflare `trusted_proxies` (`production.rb`) + `BUNDLE_WITHOUT="development:test"` + asset `gzip -9 -k` + `WEB_CONCURRENCY: 1` + `retain_containers: 2` (`AUD-014`, `AUD-015`, `AUD-016`, B1/B2).
   - On Hetzner host: automated off-site backups, UFW + `fail2ban` + SSH hardening (`PasswordAuthentication no`, `X11Forwarding no`), `journald` `500M` cap, `/etc/docker/daemon.json` log rotation, 2 GB swap, container memory limits, and scheduled reboot for kernel `7.0.0-44` + `libc6` (`AUD-009`, A2/B3).
   - Remove dangling `myrss.desisaga.com` A record (until deployed), add `DMARC` + `CAA`, configure port 587 SMTP relay for Rails + Nextcloud (`AUD-011`, `AUD-028`, B6).
3. **P2 — Code Optimization, Data Correctness & Hardening**
   - Detailed file-by-file, line-by-line code optimizations (batch/memoized `cart_items`, `FestivalImagesHelper` & `Product#primary_image`, `PanchangCalculator` + `Asia/Kolkata` TZ + 2027–2030 dates fix, `User`/`Authentication`/`Sessions`/`Passwords`/`CartItems`/`Checkouts` hardening, Blazer read-only SQLite, CSP rollout, schema constraints migration, Tailwind `@source` + Pagy 9.4 CSS + ETag stability). See companion **Code Optimization Plan** artifact (`code_optimization_plan.md`).
4. **P3 — Testing, CI & Docs Alignment**
   - Fix `ci.yml` `system-test` job, fix 24 RuboCop offenses in `db/seeds.rb`, eliminate flaky tests, write comprehensive tests for all untested areas, fix `scripts/basecamp-sync.mjs` & `scripts/oci/*`, and synchronize project documentation.
