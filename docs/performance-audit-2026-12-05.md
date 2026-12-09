# Performance audit — 2026-12-05

> **Status Update (2026-12-09 — Post-Deploy `69367ce`):**
> - **A1 (Delete `nextcloud:28-apache`):** ✅ Done 2026-12-05 (`1.81 GB` freed).
> - **A2 (`journald` `500M` cap + Docker log rotation):** ✅ Live 2026-12-09 (`2.0 GB → 209 MB`, root disk `8.5 / 38 GB`, 24%).
> - **B1 (Cloudflare CDN):** ⏳ Server prerequisites (`forward_headers: true` + `trusted_proxies`) **live** in `69367ce`; ready for manual Namecheap → Cloudflare DNS cutover (SSL Full Strict).
> - **B2 (Precompressed assets):** ✅ Live 2026-12-09 (`gzip -9 -k`; Tailwind CSS `53.6 KB → 9.7 KB`, -82%).
> - **B3 (`fail2ban` + UFW + SSH hardening):** ⏸️ Parked (deferred by user 2026-12-09; kernel upgraded & rebooted to `7.0.0-48-generic`).
> - **B4 (Nextcloud weight):** ⏳ Accepted (covered by B1 Cloudflare).
> - **B5 (`robots.txt` + canonical + Meta `®ion=` 301 trap fix):** ✅ Live 2026-12-09.
> - **B6 (SMTP port 587 relay):** ⏸️ Parked (Rails mailer ready in `production.rb`).
> - **B7 (Ahoy hygiene + 404 fix + 90d retention + IST Blazer SQL):** ✅ Live 2026-12-09.
> - **Full consolidated remaining tracker:** See [`AGENTS.md`](../AGENTS.md) → *Next Steps*.

**Trigger:** "The server seems to be slow."
**Verdict:** the server is *not* slow. Application work is 4–20 ms per request.
What feels slow is **network distance** (164 ms RTT to Nuremberg, no CDN) plus a
handful of real but secondary defects listed below.

Host: `ubuntu-4gb-nbg1-2` (Hetzner CX23 `nbg1`, `2.28.69.167`), 2 vCPU, 3.7 GiB RAM,
no swap, 38 GB disk (34% used).

## Measurements

| Signal | Value | Interpretation |
|---|---|---|
| Load average / CPU | 0.05 / 0.12 / 0.09 — 100% idle, 0% iowait, 0% steal | not CPU or disk bound |
| RAM | 2.0 GiB used of 3.7 GiB, 1.7 GiB available, no swap | healthy headroom |
| App server-side TTFB | 22–32 ms (`/`, `/products`) | app is fast |
| Rails request log | `Completed 200 OK in 4–17 ms` | app is fast |
| Client ↔ server RTT | **164 ms**, 0% packet loss | ← the actual problem |
| Home page, 12 samples | TTFB 0.45–0.52 s, total 0.73–0.85 s, no spikes | distance, not jitter |
| Home page weight | 77 KB HTML, 0.37 MB images (6), 3 web fonts | light |
| Nextcloud `/login` | 19 blocking requests; `core-common.js` 5.75 MB raw → **1.2 MB gzipped** | heavy |

Cold page view to `desisaga.com` spends ~490 ms before one byte of HTML arrives:

```
TCP handshake 155 ms + TLS handshake 160 ms + request 175 ms  ≈ 490 ms
```

Then the app answers in 9 ms. The cost is entirely round trips on a 164 ms path.

## Finding 1 — No CDN in front (highest impact)

`desisaga.com` resolves straight to the origin:

```
$ dig +short desisaga.com A
2.28.69.167            # Hetzner Nuremberg, no proxy
$ dig +short desisaga.com NS
dns1.registrar-servers.com.   # Namecheap, not Cloudflare
```

Cloudflare was chosen in the infra plan (`docs/plans/`) but never switched on.
Every Indian visitor pays ~155 ms per round trip to Germany.

**Fix:** move the nameservers at Namecheap to Cloudflare, proxy the A record
(orange cloud), SSL/TLS mode **Full (strict)** so kamal-proxy's certificate stays
valid. Assets and HTML then serve from the nearest edge (Mumbai ~25 ms).
**Impact:** ~6× lower perceived latency for every page. Highest ROI item on this list.

## Finding 2 — Rails assets are served uncompressed

```
/assets/turbo.min-*.js     105 KB, vary: Accept-Encoding, NO content-encoding
/assets/stimulus.min-*.js   46 KB, vary: Accept-Encoding, NO content-encoding
/assets/tailwind-*.css      54 KB, vary: Accept-Encoding, NO content-encoding
```

`public/assets` in the container contains **zero `.gz` files**, so Thruster (on
port 80 in front of Puma) advertises `vary: Accept-Encoding` but has nothing
compressed to serve. ~204 KB ships where ~60 KB would do.

**Fix:** precompress at build time (`gzip -9 -k` over `public/assets` in the
Dockerfile step after `assets:precompile`), or add `Rack::Deflater` in production.
**Impact:** ~70% fewer bytes on every cold asset load; matters most on Indian 4G.
Ships with a deploy.

## Finding 3 — Nextcloud front-end weight

`meetings.desisaga.com` renders in 58–66 ms server-side, but the page is heavy:

```
/dist/core-common.js   5.75 MB raw → 1.2 MB gzipped → 1.45 s on a 164 ms link
19 blocking CSS/JS requests on /login
```

This is stock Nextcloud 35 behaviour, not a misconfiguration. Accept it, or put a
CDN in front (Finding 1 covers both hostnames).

**Related:** Talk has no HPB and no TURN (`docs/meetings-nextcloud.md`). Calls are
P2P/in-browser; laggy *calls* are a media-path problem, unrelated to HTTP latency.

## Finding 4 — SSH brute force + uncapped journald

```
337 ssh authentication attempts in the last hour
760 unique source IPs in 7 days
top offenders: 176.53.159.197, 176.53.159.198, 195.88.211.211
journald: 2.0 GB, no SystemMaxUse cap
TCP: 539,004 segments retransmitted (5.2%) — inflated by SYN-ACK retries to scanners
```

None of this slows the app, but it floods the logs (2 GB of journal) and the
retransmit counter makes real packet-loss diagnosis harder.

**Fix:** install `fail2ban` with an `sshd` jail (`maxretry 5`, `bantime 1h`), and set
`SystemMaxUse=500M` in `/etc/systemd/journald.conf`.
**Impact:** ~1.5 GB disk back, quiet logs, cheaper future diagnosis.

## Bonus finding — crawl trap on filtered product URLs

`kamal-proxy` logs show ~76% of all requests (265 of 351 in a 10-minute window) are
Meta's crawler walking nonsense permutations of the catalog filters:

```
?category=Onam®ion=odisha®ion=odisha®ion=west-bengal®ion=...
```

`®ion` is the legacy `&reg` HTML entity — Meta's parser mangles `&region=` into
`®ion=` and then loops, accumulating params. **Our HTML is correct**: `/products`
emits properly escaped `&amp;region=` (verified: zero `®`, zero raw `&region`), so
this is the crawler's bug, not ours.

The consequence is still ours: 17 categories × 13 regions × pagination is an
effectively unbounded set of indexable permutations, with no `canonical` and no
`robots.txt`. It wastes crawl budget and will produce junk search results.

**Fix:** add `robots.txt` rules for query-string URLs
(`Disallow: /*?*` for crawlers, or allow only bare `/products`), and emit
`<link rel="canonical">` pointing at the unfiltered category page on filtered views.

## Side investigation — Nextcloud guest creation hangs

Reported: adding a guest and assigning groups hangs the site.

**Root cause found and reproduced: a self-retriggering Vue watcher in the guest app's
own group picker.** Not the server, not mail, not the Contacts app.

`guests` 4.10.1, `js/guests-init.mjs` → `GroupSelect`:

```js
watch: {
  modelValue(e) { e.length === 0 && (this.selected = []) },          // new [] each run
  selected()    { this.$emit('update:modelValue', this.selected.map(s => s.gid)) }
}
```

The parent mirrors it straight back (`@update:model-value="v => guest.groups = v"`).
The moment an **empty** selection comes out of `NcSelect` — i.e. clearing or deselecting
the group you just picked — the two watchers ping-pong indefinitely:

```
NcSelect emits []   →  selected = []      (new array)
selected watcher    →  emits []           (new array)
parent              →  guest.groups = []
modelValue watcher  →  selected = []      (new array)  →  …forever
```

Reproduced locally with Vue 3.5 and the app's exact component logic:

```
Maximum recursive updates exceeded. This means there is a reactive effect that is
mutating its own dependencies and thus recursively triggering itself.
```

Consequences that match the server evidence exactly:

- **No Save/Invite click is needed** — the loop starts on the dropdown interaction.
- **Zero network traffic** is produced, which is why the create request never arrives.

Server evidence (the loop is client-side only):

| Time (UTC) | Request | Result |
|---|---|---|
| 19:46:26 | `GET /ocs/v2.php/apps/guests/api/v1/groups` | 200, 901 B |
| 19:46:26 | `GET .../guests/api/v1/languages` | 200, 2.2 KB |
| 19:52:39 | same two requests | 200 |
| — | `PUT .../guests/api/v1/users` (create) | **never arrived** |

Supporting state: 13 Apache workers idle, 0 pending connections on :80, MariaDB 2/151
connections, no lock waits, no deadlocks, no `app=guests` entries in `nextcloud.log`,
no 5xx. Worst case on this instance: exactly one group (`admin`) and
`shareapi_only_share_with_group_members` **off**, so the picker starts empty instead of
pre-selecting.

Earlier note corrected: the tab was **not proven hard-frozen** — later logs show
dashboard/heartbeat polling continuing after 19:52 (`PUT /ocs/v2.php/apps/user_status/api/v1/heartbeat`
at 20:29:24), so the UI most likely stopped short of submitting rather than pinning the
main thread. The watcher cycle is nonetheless confirmed by local repro.

Notes:

- **4.10.1 is the latest release** (2026-10-13; appstore reports up to date), so this is
  an upstream bug. Options: hot-patch the bundled JS (one-line guard — emit only when
  the selection actually changed; reversed by the next app update), wait, or file
  upstream with the watcher pair above.
- **Installing the Contacts app does not help.** The header contacts menu only *links*
  to `/apps/contacts`; the crash lives in the guest app's component. No shared code
  path, and Contacts is irrelevant to Talk calls too.
- Talk's "Invite guest" (`js/guests-talk.mjs`) opens the same dialog, so it hangs the
  same way. A conference call needs no guest: create a **public conversation** and
  share the join link.

Two blockers found while investigating:

1. **No mail transport at all.** `mail_smtpmode` unset, `sendmail` and `msmtp` both
   absent from the container. Guest invitations cannot be emailed even if the UI works.
   **Hetzner Cloud blocks outbound 25 and 465** (verified from the box: both fail to
   connect) and **587 is open** (live `220 smtp.gmail.com ESMTP` banner; Brevo,
   SendGrid, Zoho and Mailgun also reachable on 587). Self-hosting on port 25 is
   impossible here — a relay on **587 + STARTTLS** is the only route. Recipe:
   `mail_smtpmode=smtp`, `mail_smtphost`, `mail_smtpport=587`, `mail_smtpsecure=tls`,
   `mail_smtpauth=1`, `mail_smtpname`, `mail_smtppassword`, `mail_from_address`,
   `mail_domain`.
   Side note: `InviteService::sendInvite()` catches `\Exception` and only logs, so a
   mail failure will **not** abort creation — the account still gets made.
2. **Cron throws on every run** — Nextcloud 35 `JobClassesRegistry` race with Talk:
   `SQLSTATE[23000] 1062 Duplicate entry 'OCA\Talk\BackgroundJob\RetryNotificationsJob' for key 'class_index'`.
   35 of 76 jobs did run in the last hour, so it is partial, not total.

Workaround that works today (no groups flag exists, and the CLI never emails):

```bash
occ guests:add admin <email> --generate-password --display-name="Name"
occ group:adduser admin <email>
```

`occ guests:list` confirmed "No guests created" — nothing was half-written.

## Priority

| # | Item | Effort | Impact | Needs deploy? |
|---|---|---|---|---|
| 1 | Cloudflare in front (Full strict) | DNS change | ~6× better latency for all users | no |
| 2 | Precompress assets / `Rack::Deflater` | small | −70% asset bytes | yes |
| 3 | fail2ban + journald `SystemMaxUse=500M` (journald is the last disk item; image reclaimed 2026-12-05) | small | 1.5 GB disk, quiet logs | no |
| 4 | Nextcloud weight | none (accept) or CDN | perceived speed on meetings | no |
| 5 | robots.txt + canonical for filtered URLs | small | stops crawl trap | yes |
| 6 | Nextcloud mail relay on **587** (25/465 blocked by Hetzner) | small | guest invites / notifications actually send | no |
| — | Guest picker loop (`guests` 4.10.1 upstream) + cron duplicate-key crash | medium | guest UI unusable until hot-patched | no |

See also `docs/meetings-nextcloud.md` → *Server capacity & usage* for the disk/RAM
breakdown, and `AGENTS.md` → *Next Steps* item 0 for the pre-deploy gate.
