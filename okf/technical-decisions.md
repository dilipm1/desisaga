---
title: Desi Saga — Technical Decisions
kind: okf/technical-decisions
version: 2.0.0
owner: Technical Lead / PO
last_updated: 2026-12-09
status: active
tags: [adr, decisions, architecture]
---

# Desi Saga — Technical Decisions (ADR-style)

> **Context** → **Decision** → **Consequences** → **Status**. Add a new ADR when a non-trivial decision is made. Keep the newest on top.

---

## ADR-010: 6-Wave Production Security, Media & Performance Hardening (2026-12-09)

- **Date**: 2026-12-09
- **Status**: Accepted & Live (`69367ce`)
- **Context**: Deep audit (`docs/audits/2026-12-09-full-code-and-infra-audit.md`) surfaced 73 gem CVEs, Ruby `4.0.6` `CVE-2026-132825`, unauthenticated `/basecamp/capture` + XSS `basecamp-callback.html`, 404→`/login` redirect loop (68.3% Ahoy noise), Meta `®ion=` crawl trap (96.5% traffic), corrupt 7.2 MB PDF image causing live 500s, 52 MB regional images, uncompressed assets, `965 MiB` Puma RSS, and 9+ incorrect 2027–2030 Panchang dates.
- **Decision**: Upgrade Ruby `4.0.10` / Rails `8.1.4.1` / Puma `8.2.0`; delete Basecamp capture/XSS endpoints; replace catch-all route with `ErrorsController` (`exceptions_app`); enforce read-only Blazer SQLite (`?readonly=true`); remove unused `image_processing`/`libvips` (`variant_processor = :disabled`); replace 6 corrupt/mismatched regional photos with bespoke `-v2.jpg` (`52 MB → 2.27 MB`); precompress assets (`gzip -9 -k`); set `WEB_CONCURRENCY: 1`, `forward_headers: true`, Cloudflare `trusted_proxies`, `Asia/Kolkata` TZ, and `Content-Security-Policy-Report-Only`.
- **Consequences**: 0 CVEs, 0 Brakeman warnings, 0 RuboCop offenses, 57 tests / 468 assertions green; Docker image `1.07 GB → 678 MB`; live `desisaga-web` RSS `965 → 249.2 MiB`; Tailwind wire size `53.6 KB → 9.7 KB`.

## ADR-009: Own Panchang Calendar Engine (Option B Lahiri Table + Regional Variants)

- **Date**: 2026-08-31 (Astronomically verified 2026-12-09)
- **Status**: Accepted & Live
- **Context**: Static annual festival dates drifted across lunar years and failed to model state-specific regional observations (e.g., Thai Pongal / Uttarayan / Maghi Lohri / Ellu Bella).
- **Decision**: Pre-computed Lahiri ayanamsa table (`data/festivals_generated_2026_2030.json`, 14 base festivals + regional aliases) served via frozen O(1) lookup in `lib/panchang_calculator.rb` and `lib/festivals.rb` under `Asia/Kolkata` timezone, with Meeus Ch.25/47 live stubs for post-2030 extension.
- **Consequences**: Zero external API dependency or runtime latency; 2026–2030 dates verified by automated lunar-delta invariant tests.

## ADR-008: Single-VPS Deployment on Hetzner CX23 (`nbg1`) via Kamal 2 + `kamal-proxy`

- **Date**: 2026-09-01 (Upgraded to kernel `7.0.0-48-generic` & `journald` `500M` cap 2026-12-09)
- **Status**: Accepted & Live
- **Context**: Needed predictable low-cost hosting (~€6/mo) supporting persistent SQLite + Solid stack + HTTPS without Vercel serverless filesystem limits.
- **Decision**: Deploy via Kamal 2 + Docker to Hetzner CX23 (`2.28.69.167`, Nuremberg), sharing `kamal-proxy` (Let's Encrypt TLS) with `meetings.desisaga.com` (Nextcloud 35), with Cloudflare Free CDN in front (Gate B1). No FreshRSS on production.
- **Consequences**: Full control over SQLite/Solid Queue/Blazer BI at ~€6/mo; requires host-level ops hygiene (consolidated in `AGENTS.md`).

## ADR-007: Migration from Next.js 16 to Ruby on Rails 8.1 "Majestic Monolith"

- **Date**: 2026-08-23
- **Status**: Accepted & Live (**Supersedes ADR-001, ADR-003, ADR-005, ADR-006**)
- **Context**: Next.js + JSON file storage (`data/products.json`) + `localStorage` cart + NextAuth created multi-toolchain overhead and broke admin writes on read-only serverless filesystems.
- **Decision**: Rewrite as a single Ruby on Rails 8.1 application with Hotwire (Turbo + Stimulus via Importmap, zero Node.js), Tailwind CSS v4, SQLite + Solid Cache/Queue/Cable, server-side `session[:cart]`, and Rails 8 built-in bcrypt session authentication. Archive `specs/openapi.yaml`.
- **Consequences**: Single repo, single runtime, persistent SQLite admin CRUD, sub-20ms server responses, and straightforward Kamal deploys.

## ADR-006: Admin Inventory on JSON File Storage (Superseded by ADR-007)

- **Date**: 2026-08-19
- **Status**: Accepted (supersede planned — migrate to Supabase before production)
- **Context**: Admins need to add products (with samagri/ritualContents) without a database in the MVP. Next.js API routes can read/write files locally.
- **Decision**: Product CRUD via `/api/admin/products` (GET/POST/DELETE) backed by `data/products.json` using Node `fs`. No auth middleware on the API route yet (local-only MVP).
- **Consequences**: Works locally and is instantly visible on the storefront; **writes do NOT persist on Vercel serverless** (read-only FS) — admin-added products vanish in production. Requires Supabase/DB migration (ADR will follow) and API-route auth before public deploy.

## ADR-005: Authentication via NextAuth v4 (Google + Admin Credentials)

- **Date**: 2026-08-19
- **Status**: Accepted
- **Context**: Site needs customer social login and a separate admin-only login for inventory management. App Router (Server Components by default) constrains how client auth context is wired.
- **Decision**: `next-auth` v4 with two providers: Google OAuth (customers) and a Credentials provider (admin, email/password from `ADMIN_EMAIL`/`ADMIN_PASSWORD` env). Roles assigned in jwt/session callbacks (`user` | `admin`). `SessionProvider` wrapped in a client component (`src/app/providers.tsx`) because `layout.tsx` is a Server Component.
- **Consequences**: Single auth system for both personas; admin creds are env-based (no DB users) — must change defaults before production; Google login inert until `GOOGLE_CLIENT_ID/SECRET` are configured; role claim trusted from email match for admin.

## ADR-004: Operating Framework — PROMPT → CONTEXT → LOOP → GRAPH → DELIVER

- **Date**: 2026-08-12
- **Status**: Accepted
- **Context**: The project needed a repeatable way to turn AI-assisted work into managed workflows instead of unbounded single chats. Inspiration: Greg Isenberg, "Why Graph Engineering will 10x your Claude/Codex."
- **Decision**: Adopt the framework as the operating model for delivery:
  - **PROMPT** = well-formed user stories (given/when/then + acceptance criteria).
  - **CONTEXT** = `specs/`, `okf/`, `data/`, `AGENTS.md`, `docs/knowledge-graph.md`.
  - **LOOP** = writer/checker separation; CI checks; Basecamp check-ins + cycle retrospective → action items.
  - **GRAPH** = every Epic mapped to jobs/arrows/shared state; Level 1 manual → Level 2 repo-based → Level 3 tool-automated.
  - **DELIVER** = shippable increments (deployed previews, merged PRs, released catalogs).
- **Consequences**: Requires documentation upkeep; prevents the "one giant chat" trap; adds a bit of overhead per story (graph nodes) that pays off in traceability.

## ADR-003: Contract-First API Specs

- **Date**: 2026-08-12
- **Status**: Accepted
- **Context**: MVP has no server API, but Stripe/webhooks/order flows will need contracts. Fowler's spec-driven development: spec is the source of truth.
- **Decision**: Author `specs/openapi.yaml` contract-first; generate TypeScript types from it; implement routes against the contract.
- **Consequences**: Types stay in sync; easier to add server routes later; requires regeneration discipline on contract change.

## ADR-002: Knowledge Management via OKF

- **Date**: 2026-08-12
- **Status**: Accepted
- **Context**: Team knowledge was scattered (AGENTS.md, SESSION.md, chat). Google's Open Knowledge Format standardizes artifacts with metadata/context/decision/implementation/status.
- **Decision**: Create `okf/` for project overview, product backlog, technical decisions, onboarding, retrospectives, roadmaps. Each document carries YAML frontmatter metadata.
- **Consequences**: Single discoverable source for non-code knowledge; onboarding < 1 day; requires maintenance discipline each sprint.

## ADR-001: Tech Stack (MVP)

- **Date**: 2026-07-15
- **Status**: Accepted
- **Context**: Need a lightweight, mobile-first store; no database; Indian market focus; free hosting.
- **Decision**: Next.js 16 (App Router, TypeScript) + Tailwind CSS v4 + shadcn/ui + Stripe + Vercel + lucide-react. Cart = React Context + localStorage. No database for MVP.
- **Consequences**: Fast to build and deploy; cart not shared across devices; Stripe requires Indian business entity for INR activation (deferred).
