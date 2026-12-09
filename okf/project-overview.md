---
title: Desi Saga — Project Overview
kind: okf/project-overview
version: 2.0.0
owner: Product Owner
last_updated: 2026-12-09
status: active
tags: [ecommerce, festival, gifting, rails8, production]
---

# Desi Saga — Project Overview

## Metadata

| Field | Value |
|---|---|
| **Product** | Desi Saga (desisaga.com) |
| **Concept** | Indian Hindu festival & ritual gift hampers |
| **Mission** | Deliver ritual-ready hampers before every Indian festival, packed with authentic samagri and delivered on time. |
| **Vision** | India's most trusted platform for festival & ritual gift hampers. |
| **Stage** | Live in Production (`https://desisaga.com`, deployed `69367ce` on Hetzner CX23) |
| **Model** | DTC ecommerce (Rails 8.1 + SQLite Majestic Monolith; Stripe demo checkout stubbed until onboarding) |

## Context

Indian festivals are calendar-driven events. Gifting during festivals is a deep cultural ritual (shagun, samagri, aashirwad). Existing options are generic gift shops or last-minute chaos. Desi Saga pre-curates hampers so the customer never assembles a hamper manually.

### Who it serves

- **Primary**: NRIs and urban Indians sending festival gifts home to family.
- **Secondary**: Families hosting pujas/ceremonies needing a complete kit.

### Problem being solved

1. Festival dates move (lunar calendar) — people forget.
2. Assembling ritual-ready items is time-consuming and error-prone.
3. Generic gift boxes miss the ritual details that matter.

## Decisions

- **Tech**: Ruby on Rails `8.1.4.1` (Ruby `4.0.10`), Hotwire (Turbo + Stimulus via Importmap), Tailwind CSS v4, SQLite + Solid stack, Kamal 2 on Hetzner CX23 (`2.28.69.167`).
- **Cart**: Server-side `session[:cart]` (memoized batch-loaded `CartItem`) — no `localStorage`.
- **Design**: "Night of the celebration" — dark ritual canvas, firelight accents.
- **Payments**: Demo checkout stub now; Stripe India (INR/UPI) + International (USD/GBP) deferred until merchant onboarding.

## Implementation (Current State — 2026-12-09)

| Area | Status |
|---|---|
| Landing page (hero, calendar, featured, regional variants) | ✅ Live |
| Product catalog (25 hampers, 17 categories, region/search/sort, Pagy 12) | ✅ Live |
| Product detail + add to cart + Cart & Demo Checkout | ✅ Live |
| Own Panchang engine (2026–2030 verified, `Asia/Kolkata`) | ✅ Live |
| Admin inventory CRUD + read-only Blazer IST analytics (`/admin/blazer`) | ✅ Live |
| Production deploy (Hetzner CX23 `2.28.69.167`, `desisaga.com` + `www` 301) | ✅ Live (`69367ce`) |
| 6-Wave Security, Media & Perf Hardening (0 CVEs/Brakeman/RuboCop, 57 tests) | ✅ Live (`69367ce`) |
| Cloudflare CDN cutover (Gate B1 — server `forward_headers`/`trusted_proxies` ready) | ⏳ Manual DNS cutover |
| Real Stripe payments (EPIC-3) & Orders (EPIC-5) | ⏸️ Parked (consolidated in `AGENTS.md`) |

## Success Metrics

| Metric | Target |
|---|---|
| Lead time (story → prod) | < 3 days |
| Spec adherence | > 90% |
| Knowledge uptime (onboarding) | < 1 day |
| On-time delivery rate | > 95% |
| GMV per festival season | TBD after launch |

## References

- [Project ToDos & Roadmap](../docs/ProjectToDos.md)
- [Knowledge Graph](../docs/knowledge-graph.md)
- [Technical Decisions](./technical-decisions.md)
- [Product Backlog](./product-backlog.md)
- [Onboarding](./onboarding.md)
- [AGENTS.md](../AGENTS.md)
