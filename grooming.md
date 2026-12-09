# Desi Saga — Backlog Grooming Plan (2026-09-01 Post-MVP)

> Created after first MVP deployed to production at `https://desisaga.com` (www→apex 301). Backlog v1.1.1 (6 epics, 27 todos). Use with `data/backlog.json` (source) + `okf/product-backlog.md` (mirror) + Basecamp `48475118`.

## Current State Analysis

**Production Status (Updated 2026-12-09 — Live @ `69367ce`):**
- ✅ **Live at `https://desisaga.com`** with query-preserving www→apex 301 redirect, Ruby `4.0.10`, Rails `8.1.4.1`, Puma `8.2.0` (`249.2 MiB` RSS on Hetzner CX23 kernel `7.0.0-48-generic`)
- ✅ **25 hampers seeded** (6 regional photos upgraded to bespoke `-v2.jpg`, `52 MB → 2.27 MB`); 2026–2030 Panchang verified (`Asia/Kolkata`)
- ✅ **15 stories shipped** (EPIC-1,2,4) + **2026-12-09 6-Wave security/performance hardening live** (0 CVEs, 0 Brakeman, 0 RuboCop, **57 tests / 468 assertions green**)
- ✅ **7 gray stories** (EPIC-3,5) - Stripe & Admin order features (stubs only per PO)
- ✅ **5 backlog stories** (EPIC-6 DS-601–604 + DS-102 price slider) — `DS-601a` schema skeleton (`buckets`, `recordings`, `product_recordables`) hardened in `20261209000001` (unique slug dropped for immutable versioning)
- 📌 **Remaining ops & product items consolidated in [`AGENTS.md`](AGENTS.md) → Next Steps**

**Backlog Health (v1.1.1):**
- **EPIC-1 (Must)**: 5/5 shipped, 1 backlog (DS-102 price slider) — `hill: shipped`
- **EPIC-2 (Must)**: 4/4 shipped — `hill: shipped`
- **EPIC-3 (Won't)**: 1/5 shipped (DS-305), 4 backlog/Won't — `hill: gray` (Stripe stub)
- **EPIC-4 (Must)**: 6/6 shipped incl. DS-406 www→apex — `hill: shipped`
- **EPIC-5 (Won't)**: 0/3 shipped — `hill: gray` (Admin stub, Order postponed)
- **EPIC-6 (Must)**: 0/4 backlog — `hill: gray` (new tech focus)

## Prioritization Framework

### Immediate Priority (Next 2–4 weeks)

**1. EPIC-6: Majestic Monolith Hardening (Must)**
- Why: Foundation for scaling, Basecamp-inspired chassis (`okf/technical-architecture.md:1`)
- Current: 0/4 backlog (DS-601–604)
- Risk: Without this, future growth constrained; delegated types/buckets/events needed before Stripe/orders scale

**2. EPIC-3: Stripe Integration (Won't but stub improvement)**
- Why: Customer expectation, payment is core to ecommerce
- Current: DS-305 shipped (success page), DS-301–304 backlog/Won't (real Checkout/UPI/webhooks postponed)
- Decision: Keep `Won't` per PO until host chosen, but improve demo stub UX (shipping parity done `99_900`)

**3. EPIC-5: Admin & Order Management (Won't)**
- Why: Internal ops
- Current: Admin CRUD shipped, DS-501–503 backlog/Won't (order list/refund pending Stripe)
- Deferred until Stripe/host chosen

### Medium Priority (Next 4–8 weeks)

**4. EPIC-1 DS-102: Price Range Filter (Should)**
- Why: Completes filtering alongside category/region/search/sort+pagy 12
- Current: Backlog; sort `price/price.desc` exists
- Effort: Slider → grid real-time; small but visible UX win

**5. EPIC-6 Subtasks: Bucket + Events (Should)**
- DS-602 bucket access (region/shop scoping), DS-603 events/version history
- Essential for multi-region + audit

## Recommended Grooming Sessions

### Session 1: Technical Architecture (EPIC-6)
- **DS-601** Recording + ProductRecordable delegated type
- **DS-602** Bucket + bucketable access (Shop, Region)
- **DS-603** Events + immutable version history
- **DS-604** Solid Queue polish + Mission Control (`/jobs` admin)
- Questions: concurrent product updates? audit level? multi-region isolation?

### Session 2: User Experience Completion (EPIC-1/2)
- **DS-102** Price range slider
- **DS-203** Ritual-ready trust note enhancement (per-item tick)
- Questions: price granularity? verification detail?

### Session 3: Payment Infrastructure (EPIC-3)
- **DS-301** Enhance demo checkout UX
- **DS-305** Order confirmation improvements
- Questions: payment methods initially? failure handling?

## Implementation Strategy

### Phase 1: Technical Foundation (Weeks 1–4)
1. DS-601 delegated types (Recording → recordable)
2. DS-602 bucket system (region/shop)
3. DS-603 event system (audit trail)
4. DS-604 Solid Queue + Mission Control

### Phase 2: User Experience (Weeks 5–8)
1. DS-102 price range slider
2. DS-203 ritual verification enhancement
3. DS-107 festival images inventory (NEW 2026-09-02: Janmashtami 236149 slop → 1448136 matki; config/festival_images.yml + ActiveStorage) — see `docs/plans/images-inventory-2026-09-02.md:1`
4. Polish hero/calendar (DS-406 done)

### Phase 3: Payment Enhancement (Weeks 9–12)
1. DS-301 demo checkout flow
2. DS-305 order confirmation

## Risk Mitigation

- **Technical**: EPIC-6 complexity → split into small increments; slider integration → start simple
- **Business**: Without real Stripe, conversion limited → document limits, plan future; without admin, ops limited → customer-facing first

## Next Steps

### Immediate (This Week)
1. Schedule grooming sessions for EPIC-6 and DS-102
2. Assign story owners
3. Set up testing for new features
4. Update Basecamp priorities

### Short-term (Next 2 Weeks)
1. Begin DS-601
2. Start DS-102
3. Review Stripe demo stub
4. Document decisions

### Medium-term (Next Month)
1. Complete EPIC-6 foundation
2. Ship price slider
3. Improve checkout
4. Prepare next deploy

## Recommendation Summary

**High Priority (Must Do First):**
1. EPIC-6 Technical Foundation — cannot scale without
2. DS-102 Price Range — completes core UX
3. EPIC-3 Payment Enhancement — improves conversion

**Medium Priority:**
1. DS-602/DS-603 Bucket + Events — multi-region + audit

**Low Priority (Defer):**
1. EPIC-5 Admin — until Stripe/host
2. DS-604 Mission Control — nice to have

---
*Backlog refs: `data/backlog.json:1` v1.1.1, `okf/product-backlog.md:1`, `SESSION.md:1`, `AGENTS.md` Current Status. Infra: Hetzner CX23 `nbg1` `2.28.69.167` (`config/deploy.yml:10`), Kamal SAN `desisaga.com + www` (`config/deploy.yml:18`), `config/routes.rb:2` www→apex 301. Images: `config/festival_images.yml:1` (Janmashtami fix 2026-09-02) + `docs/plans/images-inventory-2026-09-02.md:1` long plan.*

## Next Steps — v1.2.0 Cycle 1 (added 2026-09-10)

- [x] TODO-601a Recording skeleton (~3d, Must): migrations buckets/product_recordables/recordings + models Bucket/Recording(delegated_type)/ProductRecordable — shipped & hardened 2026-12-09 (non-unique `product_recordables.slug` for immutable versioning, `creator_id` & timeline indexes)
- [ ] TODO-601b Dual-write catalog (~4d, Must): admin dual-write + rake recordings:backfill (25 hampers) + ProductsController#index via bucket.recordings scope
- [ ] TODO-102 FULL slider (~3d, Should): Stimulus price_slider_controller + Turbo Frame products-grid, ?min_price=&max_price= — app/views/products/index.html.erb:13
- [ ] TODO-602 (~4d) → TODO-603 (~3d) → TODO-604 (~2d)
- [ ] Cleanup: archive old DS-601 + update DS-102 description in Basecamp UI (EPIC-6 10259550244 / EPIC-1 10196585556)

## Next Steps — v1.3.0 Cycle 2: Bot-traffic & analytics hygiene (added 2026-12-05)

> Source: bot-traffic analysis (2026-12-05, read-only, all numbers measured — see `docs/performance-audit-2026-12-05.md:1`).
> **Problem:** 67% of daily requests are Meta's crawler trapped in `®ion=` permutations of `/products` (3,243/4,845 on Dec 4); ~27% more are `/login` fingerprinting scanners (12,844/19,731 all-time visits — but only **1** `POST /session` all day, they never try passwords). Ahoy undercounts (its tables see only 26% of requests: 1,245/4,845 on Dec 4). Real humans ≈ 20 visits in 75 days.

- [x] TODO-B5 Kill the Meta `®ion=` crawl trap (done in code 2026-12-09, pending deploy): `public/robots.txt`, `<link rel="canonical">`, `noindex` on filtered views, `ProductsController#index` param allowlisting + 301 on `®` queries.
- [ ] TODO-B1 Cloudflare in front (~1d, Must, gate B1): Namecheap NS → Cloudflare, proxy A record + SSL Full (strict). Code prereqs (`forward_headers: true` in `config/deploy.yml` + Cloudflare `trusted_proxies` in `production.rb`) added 2026-12-09 — deploy before flipping DNS.
- [x] TODO-AHOY Analytics hygiene (done in code 2026-12-09, pending deploy + `db:seed`): fixed 404→`/login` redirect via `ErrorsController`, added `Ahoy::Store#exclude?`, `ahoy_visits(started_at)` & `ahoy_events(time)` indexes, 90-day recurring purge in `config/recurring.yml`, and IST noise-free Blazer queries in `db/seeds.rb`.
- [ ] TODO-B3 fail2ban sshd jail + UFW + SSH hardening + kernel reboot (~1d, Should, gate B3): 10,406 failed auths/24h, `PasswordAuthentication yes`, 6 kernels + `libc6` pending reboot on Hetzner.
