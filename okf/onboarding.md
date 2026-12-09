---
title: Desi Saga — Onboarding
kind: okf/onboarding
version: 2.0.0
owner: Technical Lead
last_updated: 2026-12-09
status: active
tags: [onboarding, developer-guide, rails8]
---

# Desi Saga — Developer Onboarding

> Goal: get a new developer to a running local Rails 8.1 dev environment in **under 15 minutes** (zero Node.js required).

## 1. Prerequisites

- **Ruby `4.0.10`** via [`mise`](https://mise.jdx.dev/) (pinned in `.mise.toml` and `.ruby-version`)
- **SQLite 3**
- **Git** & **Docker** (only needed for production Kamal builds)

## 2. Get the Code & Boot Locally

```bash
git clone https://github.com/dilipm1/desisaga.git
cd desisaga

# Install Ruby 4.0.10 (if using mise)
mise install

# Copy env template & set ADMIN_PASSWORD (minimum 12 characters)
cp .env.example .env

# Install gems, prepare SQLite DB, and seed 25 hampers + admin + 8 Blazer queries
mise exec -- bin/setup
mise exec -- bin/rails db:seed

# Start development server (Rails + Tailwind v4 watcher)
mise exec -- bin/dev
# → http://localhost:3000
```

### 2a. Environment Variables (`.env`, gitignored, `chmod 600`)

| Variable | Purpose |
|---|---|
| `ADMIN_EMAIL` | Admin login email (default `admin@desisaga.com`) |
| `ADMIN_PASSWORD` | Admin password (min 12 chars; required on first production seed, random fallback in dev/test if unset) |
| `KAMAL_REGISTRY_PASSWORD` | GHCR push token (`gh auth token` with `write:packages`) exported when running `kamal deploy` |
| `BASECAMP_*` | Optional Basecamp 4 backlog sync (`scripts/basecamp-sync.mjs`) |

### 2b. Logins & Key Routes

- **Storefront:** `/` (festival hero + countdown + 14-base calendar), `/products`, `/cart`, `/checkout`
- **Admin Login:** `/login` → `/admin/products` (inventory CRUD) & `/admin/blazer` (read-only IST SQLite analytics)
- **Health Check:** `/up`

## 3. Run Checks Before Committing

```bash
mise exec -- bin/rails test                                       # 57 runs, 468 assertions
mise exec -- bin/rubocop                                          # 0 offenses
mise exec -- bin/brakeman --no-pager --exit-on-warn --exit-on-error  # 0 warnings
mise exec -- bin/bundler-audit check                              # 0 CVEs
mise exec -- bin/importmap audit                                  # 0 vulnerable JS deps
```

## 4. Directory Map

```
desisaga/
├── app/
│   ├── controllers/        ← Storefront, Errors (404), Sessions/Passwords, Admin CRUD
│   ├── models/             ← Product, User, Session, CartItem, Ahoy, EPIC-6 skeleton
│   ├── views/              ← ERB templates + shared festival partials
│   ├── helpers/            ← ApplicationHelper, FestivalImagesHelper, IconsHelper
│   ├── javascript/         ← Stimulus controllers (Importmap, no Node build)
│   └── assets/tailwind/    ← Tailwind v4 "Night of the Celebration" theme
├── config/                 ← Routes, deploy.yml (Kamal), blazer.yml, CSP, Ahoy, recurring.yml
├── data/                   ← backlog.json + festivals_generated_2026_2030.json
├── db/                     ← Migrations, schema.rb, idempotent seeds.rb
├── lib/                    ← panchang_calculator.rb & festivals.rb
├── public/                 ← Branded favicons, error pages, robots.txt, compressed /images/regions/
├── test/                   ← Minitest model, controller, helper & E2E integration tests
├── docs/                   ← Audits, performance/capacity reports, plans, knowledge graph
├── okf/                    ← Open Knowledge Format (overview, backlog, architecture, ADRs, roadmap)
├── specs/                  ← Archived pre-Rails OpenAPI draft (historical reference)
└── AGENTS.md               ← AI & Ops operating guide + consolidated remaining items
```

## 5. Conventions

| Topic | Rule |
|---|---|
| Framework | Ruby on Rails `8.1.4.1` (Ruby `4.0.10`), Hotwire (Turbo + Stimulus), Importmap |
| Styling | Tailwind CSS v4 tokens (`var(--color-*)`), WCAG AA (`--color-kumkum-light` for dark backgrounds) |
| Icons | Inline SVG helper (`IconsHelper#icon`), zero icon gems |
| Cart | Server-side `session[:cart]`, memoized batch-loaded `CartItem` |
| Timezone | `Asia/Kolkata` across Rails, Panchang engine, and Blazer SQL queries |
| Security | Strong params, role-only `admin?`, 12+ char passwords, read-only Blazer SQLite, no `.html_safe` on untrusted data |
| Commits | Conventional: `feat:`, `fix:`, `perf:`, `security:`, `refactor:`, `test:`, `docs:` |
| PRs | Use `.github/pull_request_template.md`; CI runs RuboCop, Brakeman, Bundler/Importmap Audit, Minitest & seed replant |

## 6. Where to Read First

1. `AGENTS.md` — live status, site map, and **consolidated remaining/parked items**
2. `SESSION.md` — latest session & deploy history
3. `okf/technical-architecture.md` & `okf/technical-decisions.md` — Majestic Monolith design & ADRs
4. `grooming.md` & `okf/product-backlog.md` — prioritized product backlog
5. `app/controllers/pages_controller.rb` & `config/routes.rb` — entry points into the app

## 7. Design System Quick Reference

- **Direction**: "Night of the celebration" — dark ritual canvas, firelight accents
- **Palette**: night `#1A0B0A` · ember `#2E1210` · parchment `#F7EEDC` · flame `#E9B44C` · marigold `#E8731F` · kumkum `#C2322E` · kumkum-light `#F27975` · leaf `#8FAE6B` · line `#422A1C`
- **Type**: Rozha One (display) · Instrument Sans (body) · Space Mono (dates)
- **Signature**: `_toran_garland.html.erb` marigold doorway swag
- **Copy**: Ritual vocabulary (shagun, ritual-ready, samagri)

## 8. Working Agreements (PO)

- Every story: acceptance criteria before cycle entry.
- Every PR: reviewer must be non-author (writer/checker separation).
- Every cycle end: retrospective → action items.
- Keep all remaining ops/product tasks consolidated in `AGENTS.md` and `data/backlog.json`.
