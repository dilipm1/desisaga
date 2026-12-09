# Meetings server — Nextcloud Talk

**Status:** live at <https://meetings.desisaga.com> (2026-11-26)
**Host:** Hetzner CX23 `nbg1` — `2.28.69.167` (`ubuntu-4gb-nbg1-2`), SSH as `root`
**Purpose:** guest-only team meetings; invitees join via a link, no Nextcloud accounts required.

## Architecture

```
Internet
  │  80/443
  ▼
kamal-proxy  (basecamp/kamal-proxy:v0.9.2, owns 80/443, terminates TLS)
  ├── desisaga.com, www.desisaga.com ──► desisaga-web-<sha>:80   (Rails)
  └── meetings.desisaga.com ──────────► nextcloud-app-1:80       (Nextcloud 35 + Talk)
                                            │
                                            └── nextcloud-db-1 (MariaDB 10.11, internal only)
```

- The stack runs from `/home/dilipm/nextcloud/docker-compose.yml` on the server.
- **No host port is published for Nextcloud.** The app joins the external `kamal`
  Docker network, so it is only reachable through kamal-proxy (HTTPS).
- Data lives in the Docker volumes `nextcloud_nextcloud_data` (`/var/www/html`,
  including uploaded files and recordings) and `nextcloud_db_data` — both on the
  droplet's disk.
- `kamal-proxy` is **not** Traefik: it ignores container labels and is configured
  through its own CLI inside the container (`docker exec kamal-proxy kamal-proxy …`).

## Server capacity & usage — measured 2026-12-05

Measured on `ubuntu-4gb-nbg1-2` via `df -h`, `free -h`, `docker system df -v`,
`docker stats --no-stream`, `du -sh /var/lib/docker/volumes/*`, `journalctl --disk-usage`.

```
ubuntu-4gb-nbg1-2  (Hetzner CX23 nbg1 · 38 GB disk · 3.7 GiB RAM · no swap)
└── /dev/sda1  38 GB total │ 13 GB used │ 24 GB free (34%)
    ├── Docker  /var/lib/docker  4.1 GB
    │   ├── 1. desisaga.com  (Rails 8.1 monolith · Solid Queue/Cache/Cable)
    │   │   ├── Image  ghcr.io/dilipm1/desisaga:da21d28f  1.05 GB (227.8 MB unique)
    │   │   ├── 5 older revisions (rollback shelf)        ~1.05 GB unique
    │   │   ├── Volume desisaga_storage                   19.8 MB
    │   │   │   └── production.sqlite3 9.2 MB (+4.3 MB WAL) · queue 244 KB (+5.1 MB WAL)
    │   │   │       cable 40 KB · cache 40 KB
    │   │   └── RAM 949.6 MiB (24.9% of host)
    │   ├── 2. meetings.desisaga.com  (Nextcloud 35 + Talk)
    │   │   ├── Image  nextcloud:35-apache                2.13 GB
    │   │   ├── Image  mariadb:10.11                      459 MB
    │   │   ├── Image  alpine:latest (13 MB, unused, kept on purpose)
    │   │   ├── Volume nextcloud_nextcloud_data            1.2 GB
    │   │   ├── Volume nextcloud_db_data                   243 MB
    │   │   └── RAM 471.5 MiB (nextcloud-app 299.2 + nextcloud-db 172.3) = 12.4% of host
    │   └── kamal-proxy  (shared edge router, both hostnames)
    │       ├── Image  151 MB
    │       ├── Volume kamal-proxy-config  39.4 KB (routes + certs)
    │       └── RAM 29.25 MiB (0.8% of host)
    ├── System  /usr 1.9 GB · /var/log 2.2 GB (journald 2.0 GB) · apt+cache 268 MB · /root 14 MB
    └── tmpfs  /dev/shm 1.9 GB · /tmp 1.9 GB (both ~0% used)
```

| Metric | desisaga.com | meetings.desisaga.com | Shared (proxy/OS) |
|---|---|---|---|
| Disk — images | ~1.05 GB (227.8 MB unique) + ~1.05 GB old revisions | 2.59 GB in use (stale 1.81 GB deleted 2026-12-05) | 151 MB |
| Disk — data | 19.8 MB (SQLite) | 1.43 GB (files 1.2 GB + MariaDB 243 MB) | 39.4 KB |
| **Disk — total** | **~2.1 GB** | **~4.0 GB** | **~4.4 GB** (OS, logs, proxy) |
| **RAM (RSS)** | 949.6 MiB (24.9%) | 471.5 MiB (12.4%) | 29.25 MiB (0.8%) |

**Reading:** the meetings stack is the heavier of the two — ~4.0 GB of its own disk
(Nextcloud's image dominates) versus ~2.1 GB for the Rails shop. RAM is the tighter
resource: 2.0 GiB used of 3.7 GiB (54%), 1.7 GiB available, **no swap file**. Rails
holds ~0.95 GiB RSS; Nextcloud + MariaDB ~0.47 GiB. Disk is not a concern (26 GB free).

**Reclaim done 2026-12-05 (1.81 GB, no downtime):** the unused `nextcloud:28-apache`
image was deleted — `docker system df` went 1.826 GB → 13 MB reclaimable, host disk
13 GB/34% → **11 GB/30% (26 GB free)**. `nextcloud:28-apache` was the pre-NC-35
leftover; the running container uses `nextcloud:35-apache` (different image ID), so
`meetings.desisaga.com` was untouched — verified `status.php` 200 and `occ status`
clean immediately after. `alpine:latest` (13 MB) was kept deliberately, no harm.
Older `desisaga` revisions are Kamal rollback targets, so keep at least the previous
one and drop the rest explicitly (`docker rmi ghcr.io/dilipm1/desisaga:<old-sha>`).
Plain `docker image prune` (dangling only) will not remove these tagged images;
`docker image prune -a` would remove every unused one, rollback shelf included.

**Watch item (RESOLVED 2026-12-09):** `journald` is now capped at `SystemMaxUse=500M` / `MaxRetentionSec=14day` (`/etc/systemd/journald.conf.d/size.conf`, dropped `2.0 GB → 209 MB`), and `/etc/docker/daemon.json` enforces global container log rotation (`max-size: 10m`, `max-file: 3`).

### Post-Maintenance Capacity Update — measured 2026-12-09 (`69367ce`, kernel `7.0.0-48-generic`)
- **Disk:** **`8.5 / 38 GB` used (24%, 28 GB free)** (down from `13 GB` on Dec 5).
- **RAM:** **`1.0 / 3.7 GiB` used (`2.7 GiB` available, 0 swap)** — `desisaga-web` dropped `965 → 249.2 MiB` (`WEB_CONCURRENCY: 1`), `nextcloud-app-1` `105.1 MiB`, `nextcloud-db-1` `139.5 MiB`, `kamal-proxy` `22.2 MiB`.
- **Remaining Nextcloud items (consolidated into `AGENTS.md`):** upstream `guests` 4.10.1 Vue watcher hang, outbound SMTP port 587 relay (Gate B6, parked), `RetryNotificationsJob` cron duplicate key, 2 MariaDB setup warnings, HPB/TURN/notify_push & 2FA, and frontend weight (Gate B4, covered by Cloudflare B1).

**Page speed:** `meetings.desisaga.com` renders in 58–66 ms server-side, but `/login`
loads 19 blocking assets and `core-common.js` is 5.75 MB raw / **1.2 MB gzipped**
(~1.45 s on a 164 ms link). Stock Nextcloud 35 behaviour — see
`docs/performance-audit-2026-12-05.md` (Finding 3). A CDN fixes it for both hostnames.

## Credentials

| Item | Where |
|---|---|
| Nextcloud admin user | `admin` |
| Nextcloud admin password | **Password manager** (owner's vault). Changed 2026-12-05 via the web portal (Settings → Personal → Security). No plaintext copy on this machine — the old `ADMIN_PASSWORD.txt` was deleted 2026-12-05 as stale. |
| DB root / app passwords | `/home/dilipm/nextcloud/.env` (mode 600, local + server) |

Reset the admin password anytime (server-side fallback if the vault entry is lost):

```bash
docker exec -u www-data nextcloud-app-1 php occ user:resetpassword admin
```

Guests never need credentials — they join through `/call/<token>` links.

## Common operations

Run on the server (`ssh root@2.28.69.167`):

```bash
cd /home/dilipm/nextcloud

docker compose ps                 # status
docker compose logs -f app        # app logs
docker compose restart app        # restart Nextcloud only
docker compose up -d              # apply compose changes
docker compose down               # stop (volumes are kept)
```

### Re-register the route with kamal-proxy

Needed after the proxy is rebooted/recreated, or after the app container is
recreated and the proxy cannot resolve it:

```bash
docker exec kamal-proxy kamal-proxy deploy nextcloud \
  --host meetings.desisaga.com \
  --target nextcloud-app-1:80 \
  --tls \
  --health-check-path /status.php \
  --health-check-interval 5s

docker exec kamal-proxy kamal-proxy list   # verify
```

### Talk / occ helpers

```bash
occ() { docker exec -u www-data nextcloud-app-1 php occ "$@"; }

occ status
occ app:list | grep -E 'spreed|guests'
occ talk:room:create "Team Meeting" --public
occ talk:room:add <token> --user admin
occ talk:room:promote --owner <token> admin
occ config:system:get trusted_domains
```

## Creating a meeting and inviting guests

1. Sign in at <https://meetings.desisaga.com> as `admin`.
2. **Talk → New conversation** (or use the pre-created room).
3. Open the conversation → **Share link** → copy the `https://meetings.desisaga.com/call/<token>` URL.
4. Email that link to the invitees. They enter a display name and join — no account needed.
5. Start the call from the room.

The `guests` app (4.10.1) is enabled, but **its "add guest" dialog currently hangs the
tab** — an upstream Vue watcher loop in its group picker, triggered by clearing the
group dropdown (confirmed by local repro; 4.10.1 is the latest release). Until it is
patched, use the public-link flow above, or create the guest from the CLI:

```bash
occ guests:add admin <email> --generate-password --display-name="Name"
occ group:adduser admin <email>
```

Invitations additionally need a mail relay: **Hetzner blocks outbound 25 and 465**, so
configure SMTP on **587 + STARTTLS** (`mail_smtpport=587`, `mail_smtpsecure=tls`,
`mail_smtpauth=1`) with an external provider. Without it the invite email never sends
(creation still succeeds — the mailer error is caught and logged).

## Upgrades

Nextcloud cannot skip major versions. The compose file pins a major tag
(`nextcloud:35-apache`), so `docker compose pull && docker compose up -d` applies
patch releases within 35.x.

To move to a new major (e.g. 36):

```bash
# 1. back up first
docker exec nextcloud-db-1 sh -c 'mariadb-dump -uroot -p"$MYSQL_ROOT_PASSWORD" nextcloud' > nextcloud-db-$(date +%F).sql
docker run --rm -v nextcloud_nextcloud_data:/data -v "$PWD":/backup alpine tar czf /backup/nextcloud-data-$(date +%F).tar.gz -C /data .

# 2. change the image tag in docker-compose.yml, then
docker compose pull app && docker compose up -d app
docker exec -u www-data nextcloud-app-1 php occ upgrade
```

MariaDB 10.11 is supported by Nextcloud 35.

## Known limitations / next steps

- **No High-performance backend (HPB).** Talk is in `internal` signaling mode,
  which is fine for **2–3 participants**. Larger calls need the standalone
  signaling server (`nextcloud-spreed-signaling`). The admin overview flags this.
- **No TURN server** (deliberate). Peers that cannot connect directly may fail to
  establish media on restrictive networks. HPB does not replace TURN.
- **Recording is not enabled.** Talk reports `recording: false`; recording needs
  HPB + the Talk recording stack + ffmpeg.
- **No `notify_push`** — web works fine; desktop/mobile notifications may be delayed.
- **`myrss.desisaga.com` is not deployed.** DNS points at the server but kamal-proxy
  has no route for it, so TLS fails. This predates the meetings work.
- **Database setup check** reports one performance warning (slow query log / buffer
  pool tuning). Functional, not urgent.
- **Backups:** there is no off-site copy by design. The two Docker volumes and the
  MariaDB dump above are the backup unit.

## Troubleshooting

| Symptom | Check |
|---|---|
| TLS `internal error` on 443 | Route missing: `docker exec kamal-proxy kamal-proxy list` |
| `400` on any page | `trusted_domains` must contain `meetings.desisaga.com` |
| Wrong `http://` URLs / redirect loops | `trusted_proxies` (`172.16.0.0/12`) and `overwriteprotocol=https` |
| Guest link 404 | Room must be public (`type = 3`) and have an owner |
| App unreachable after recreate | Re-run the `kamal-proxy deploy` command above |
| Cert renewal | Automatic via Let's Encrypt; kamal-proxy stores certs in its container |

Useful config commands:

```bash
occ config:system:set trusted_domains 0 --value=meetings.desisaga.com
occ config:system:set trusted_proxies 0 --value=172.16.0.0/12
occ config:system:set overwriteprotocol --value=https
occ config:system:set overwrite.cli.url --value=https://meetings.desisaga.com
```
