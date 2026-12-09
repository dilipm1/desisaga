# Product Roadmap

> Forward-looking plan aligned to festivals, infrastructure maturity & business milestones. Updated **2026-12-09** (live production @ `69367ce` on Hetzner CX23 `2.28.69.167`).  
> **Single consolidated checklist of all remaining ops, DNS, Nextcloud, and product items:** [`AGENTS.md`](../../AGENTS.md) → *Next Steps*.

## Completed Milestones
- **2026-08-23:** Full migration from Next.js prototype to **Ruby on Rails 8.1 Majestic Monolith** (SQLite + Hotwire + Tailwind v4 + Pagy 9.4).
- **2026-08-31:** Own Option B Panchang engine (14 dated festivals + regional state variants) & 25 festival hampers.
- **2026-09-01:** Production launch at `https://desisaga.com` (Hetzner CX23 `nbg1`, Kamal 2, `www → apex` 301).
- **2026-12-09:** Full deep audit + 6-Wave security/performance hardening deployed live (`69367ce`, Ruby `4.0.10`, Rails `8.1.4.1`, 0 CVEs/Brakeman/RuboCop, 57 tests / 468 assertions, `52 MB → 2.27 MB` regional images, `gzip -9` assets, `desisaga-web` RSS `965 → 249.2 MiB`, kernel `7.0.0-48-generic`, `journald` capped `500M`).

## Horizon 1 — Immediate (DNS Cutover & Parked Ops Stabilization)
| Item | Status | Notes |
|---|---|---|
| **Cloudflare CDN (Gate B1)** | Ready (manual DNS) | Server `forward_headers` + `trusted_proxies` live; switch Namecheap NS → Cloudflare (SSL Full Strict), orange cloud `@`/`www`, add `CAA` |
| **Delete dangling `myrss` A record** | Ready (manual DNS) | FreshRSS removed/confirmed absent on `2.28.69.167`; drop `myrss` DNS record |
| **Parked host hardening** | Deferred (2026-12-09) | Off-site backups (snapshots + R2/B2), UFW/`fail2ban`/SSH `PasswordAuthentication no` (B3), optional swapfile, SMTP port 587 relay (B6), flip CSP out of `report_only` |
| **Nextcloud (`meetings.desisaga.com`)** | Open maintenance | Track `guests` 4.10.1 watcher fix, cron duplicate key, 2 MariaDB warnings, SMTP relay |

## Horizon 2 — Product & Architecture Growth (Next 1–3 Months)
| Theme | Plan | Reference |
|---|---|---|
| **EPIC-6 Majestic Monolith** | Dual-write `Recording`/`ProductRecordable` (schema already hardened in `20261209000001`), `Bucket` scoping, immutable `Events`, Solid Queue Mission Control (`DS-601`–`604`) | `grooming.md`, `okf/technical-architecture.md` |
| **Catalog UX (`DS-102`)** | Interactive price-range filter alongside category/region/search/sort | `data/backlog.json` |
| **Live Meeus Panchang** | Implement `PanchangCalculator#solar_longitude` / `tithi_at_sunrise` for post-2030 dates | `lib/panchang_calculator.rb` |
| **Real Photography & ActiveStorage** | Replace Pexels placeholders with real hamper photos; re-enable ActiveStorage uploads | `docs/plans/images-inventory-2026-09-02.md` |

## Horizon 3 — Commerce & Scale (3–12+ Months)
| Theme | Plan |
|---|---|
| **Stripe India (EPIC-3)** | Real INR/UPI checkout & webhooks (currently demo checkout stubbed until merchant onboarding) |
| **Order Management (EPIC-5)** | Persistent `Order` model, admin order dashboard, dispatch & refund workflow |
| **Customer Accounts & DB Cart** | Optional customer sign-in/OAuth and multi-device DB cart |
| **Subscriptions & B2B** | Recurring festival boxes, corporate gifting, international multi-currency shipping |
