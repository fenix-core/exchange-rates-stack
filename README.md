English | [Español](./README.es.md)

# exchange-rates-stack

Deployment repo (Docker Compose) for the exchange rates ecosystem:

| Service | Image | Repo |
|---|---|---|
| `rest-api` (back) | `fenixcoreenterprises/exchange-rates-api` (configurable: `REST_API_IMAGE`) | [`exchange-rates-api`](https://github.com/fenix-core/exchange-rates-api) |
| `web` (public site) | `fenixcoreenterprises/exchange-rates-web` (configurable: `WEB_IMAGE`) | [`exchange-rates-web`](https://github.com/fenix-core/exchange-rates-web) |
| `frontend` (management app, optional) | `fenixcoreenterprises/exchange-rates-frontend` (configurable: `FRONTEND_IMAGE`) | [`exchange-rates-frontend`](https://github.com/fenix-core/exchange-rates-frontend) |
| `traefik` (internal proxy) | `traefik:v3.8.3` | — |
| `postgres`, `redis` (db, optional) | `postgres:19.0-alpine3.25`, `redis:8.12.2-alpine3.23` | — |
| `pgadmin`, `redis-commander` (optional) | `dpage/pgadmin4`, `redis-commander` | — |

It optionally integrates with [`database-stack`](https://github.com/fenix-core/database-stack) (shared Postgres/Redis) and [`secure-reverse-proxy`](https://github.com/fenix-core/secure-reverse-proxy) (nginx-proxy-manager with TLS) by joining their networks. Without them it runs standalone.

It is also the ecosystem **hub**: the roadmap, checklists and shared decisions are in [`.ai/`](.ai/README.md) (in Spanish).

---

## Quick start

```bash
cd deployment
cp overwrite_template.env overwrite.env     # edit only what you need
./generate-env.sh                           # env_template.env + overwrite.env → .env
./generate_secrets.sh                       # creates secrets/*.txt with placeholders
./generate_random_secrets.sh                # strong random values (menu; "a" = all)

# Standalone: bundled database and cache + API + web
docker compose --profile all --profile db up -d
```

- API: `http://localhost:8181/v1/ve/bcv`
- Web: `http://localhost:8180/ve`

---

## Profiles

| Profile | Services | When to use it |
|---|---|---|
| _(default, no flag)_ | `rest-api`, `web`, `traefik` | Normal deployment: apps against external Postgres/Redis (or without persistence) |
| `all` | `rest-api`, `web`, `traefik` | Explicit alias of the default; combines with `db` / `db-tools` |
| `back` · `backend` · `api` | `rest-api`, `traefik` | Backend only |
| `front` · `frontend` · `web` | `web`, `traefik` | Public site only (pointing to an API elsewhere with `WEB_API_BASE_URL`) |
| `admin` | `frontend`, `traefik` | Management app; combine with the others (`--profile all --profile admin`) |
| `worker` | `rest-api-worker` | API background jobs (scheduler + webhooks) in a separate process; combine with the others and set `REST_API_APP_ROLE=api` (see below) |
| `db` | `postgres`, `redis` | Bundled database and cache (local / standalone) |
| `postgres` | `postgres` | Bundled Postgres only |
| `cache` | `redis` | Bundled Redis only |
| `db-tools` | `pgadmin`, `redis-commander` | Administration UIs (combine with `db`) |

Passing a `--profile` turns the default off: for API + bundled DB use `--profile back --profile db`, or `--profile all --profile db` for everything.

`rest-api` waits for `postgres` and `redis` to be healthy **only if** they are active (`depends_on … required: false`), so a startup race never leaves it running without persistence.

`traefik` always comes with `rest-api` / `web` / `frontend`: it is the only one that publishes ports (see below).

### Separate API and worker (`APP_ROLE`)

By default (`REST_API_APP_ROLE=all`) each `rest-api` replica serves HTTP **and** runs the scheduler and the webhook dispatcher; with 2+ replicas those jobs are repeated (locks prevent duplicate fetches or deliveries, but it is extra work). To scale HTTP only:

```bash
# overwrite.env
REST_API_APP_ROLE=api        # rest-api: HTTP, SSE and API key usage only
REST_API_REPLICAS=2
```

and deploy with `./deploy.sh rest-api <tag>`: with `api` it also starts/recreates `rest-api-worker` (`APP_ROLE=worker`, one replica, no Traefik; its HTTP serves `/health/*` only). It requires a database: without one the worker does not start. By hand: `docker compose --profile all --profile worker up -d`. With `api` and no worker, no fetches are scheduled and no webhooks are sent.

The `frontend` profile is a historical alias of `web`; the management app (`frontend` service) is enabled with `admin` and is not part of the default or `all`.

---

## Internal proxy (Traefik) — ADR 0010

Two-layer model: **nginx-proxy-manager** (`secure-reverse-proxy`) at the edge with TLS → **this stack's Traefik** → `rest-api` / `web` replicas.

```
Internet ─► NPM (TLS, subdomains) ─► exchange-rates_traefik:8181 ─► rest-api-1, rest-api-2…
                                   └► exchange-rates_traefik:3000 ─► web-1…
                                   └► exchange-rates_traefik:3001 ─► frontend-1 (admin profile)
```

- Traefik discovers replicas through **Docker labels** and only looks at containers of this compose project (`com.docker.compose.project`). A replica joins the pool when its healthcheck passes and leaves when it fails.
- `rest-api`, `web` and `frontend` have **no `container_name` or `ports`**, so `docker rollout` can run the old and new versions in parallel. CI enforces it.
- Traefik publishes `REST_API_EXTERNAL_PORT`, `WEB_EXTERNAL_PORT` and `FRONTEND_EXTERNAL_PORT` **only on `TRAEFIK_BIND_ADDRESS`** (`127.0.0.1` by default): reachable from the host, not from the internet. NPM comes in through the proxy network.
- It keeps NPM's `X-Forwarded-For` and adds its own hop: with NPM in front the API uses `REST_API_TRUSTED_PROXY_HOPS=2` (default); when accessing Traefik directly (localhost), `1`.
- The web BFF calls the API at `http://traefik:8181` (`WEB_API_BASE_URL`), so it keeps responding during an API rollout.
- The `frontend` BFF calls `http://rest-api:8181` directly (`FRONTEND_API_BASE_URL`): going through Traefik would add a hop, and the API would apply the login limit to the proxy's IP instead of the visitor's. In exchange, an occasional request may fail during an API rollout.
- Replicas in normal operation: `REST_API_REPLICAS` / `WEB_REPLICAS` (default `1`; ADR 0008 aims for 2 for the API). `frontend` always runs with one (ADR 0002 of its repo).

---

## Zero-downtime deployment (`deploy.sh` + docker-rollout)

One-time requirement per host: the [`docker-rollout`](https://github.com/wowu/docker-rollout) plugin (MIT).

```bash
mkdir -p ~/.docker/cli-plugins
curl -fsSL https://raw.githubusercontent.com/wowu/docker-rollout/v0.14/docker-rollout -o ~/.docker/cli-plugins/docker-rollout
chmod +x ~/.docker/cli-plugins/docker-rollout
```

```bash
cd deployment
./deploy.sh rest-api 0.0.028-alpine      # pins the tag in overwrite.env, pull, rollout, checks through Traefik
                                         # (+ recreates rest-api-worker if REST_API_APP_ROLE=api)
./deploy.sh web 0.0.010-alpine
./deploy.sh frontend 0.0.008-alpine      # management app (admin profile)
./deploy.sh all                          # redeploys the tags already pinned (API, then web)
./deploy.sh --backup exchange-rates rest-api 0.0.028-alpine   # backup-stack run before the rollout
```

What it does: validates the tag (never `latest`) → pins it in `overwrite.env` and regenerates `.env` → `docker compose pull` (a missing tag aborts before touching anything) → optional backup → ensures `traefik` is up → `docker rollout` (doubles the replicas, waits for healthy, **drains** the old ones with the `docker-rollout.pre-stop-hook` hook and removes them) → checks the response through Traefik. If the service was not running, it does the first `up`.

- **Rollback:** the same command with the previous tag.
- **Draining:** the hook creates `/tmp/drain` in the old replica, its healthcheck fails, Traefik takes it out of the pool, and the hook waits 20 s for in-flight requests to finish. Labels are read from the old container: the hook applies from the second deployment with this compose onwards.
- **Migrations:** the new replica applies migrations at startup while the old one keeps serving → backward-compatible changes only (expand/contract); destructive ones, in two releases.
- Health timeout configurable with `ROLLOUT_TIMEOUT_S` (default 180).
- CI runs a real rollout with 2 replicas under continuous load: it fails if a single request fails.

### First deployment of the management app

Requires a published `exchange-rates-frontend` Release and the API at **`0.0.020` or later** (earlier versions have no sign-in), with accounts enabled (`rest_api_jwt_secret` + database).

```bash
./generate_secrets.sh                    # creates any missing file with its placeholder
./generate_random_secrets.sh             # choose frontend_session_password
./deploy.sh frontend <tag>
```

- The first time this compose is applied, Traefik is recreated to open the new port: a few seconds of downtime for the API and the web.
- In nginx-proxy-manager, a subdomain of its own → `exchange-rates_traefik:3001`, **with TLS**: the session cookie is `Secure`. Restricting it by IP or VPN (Access List) is recommended.
- Signing in requires an account with staff roles; the first `super_admin` is assigned with the API's break-glass token.

---

## Backups (`backup-stack`)

Dumps are made by [`backup-stack`](https://github.com/fenix-core/backup-stack) on the host (pg_dump inside the Postgres container, `age` encryption, upload to S3/R2, verification, retention, monthly restore test, metrics). This repo only provides the target:

```bash
sudo cp deployment/backup/exchange-rates.env.example /etc/backup-stack/targets/exchange-rates.env
sudo nano /etc/backup-stack/targets/exchange-rates.env    # PG_CONTAINER, HC_URL, HC_URL_RESTORE
sudo backup-stack run exchange-rates
sudo backup-stack restore-test exchange-rates
sudo backup-stack schedule                                 # systemd timers
```

- `PG_CONTAINER`: `database-stack_postgres-db` in production; `exchange-rates_postgres-db` with the bundled Postgres.
- `stack_backup` / `stack_restore` roles: once per Postgres server with `sql/roles-postgres.sql` from `backup-stack` (the exact command is in its header; change the container if it is the bundled one).
- Frequency 3×/day (RPO ≤ 8 h), `KEEP_LAST=90` ≈ 30 days + a monthly copy; the restore test validates table counts in `app` and that `app.rates` is not empty.
- Before a deployment with migrations: `./deploy.sh --backup exchange-rates …`.

### Major version upgrade of the bundled Postgres (16 → 19)

Only applies to the `db` / `postgres` profile; with `database-stack`, that repo manages the version. Postgres does not open data from another major version, and since 18 the image stores it in `/var/lib/postgresql/<version>/docker`: with the old volume the container **aborts without touching it**. The data has to be moved with a dump, **before** updating the repo (the service is down meanwhile):

```bash
# 1. With the old version still running: stop the writers and take the dump
docker compose --profile all --profile worker stop rest-api rest-api-worker
docker compose exec -T postgres pg_dump -U postgres -Fc exchange_rates > exchange-rates.dump
docker compose --profile db down

# 2. Copy the old volume (rollback) and delete it
docker volume create exchange-rates_postgres_data_pg16
docker run --rm -v exchange-rates_postgres_data:/from:ro -v exchange-rates_postgres_data_pg16:/to alpine:3.25 cp -a /from/. /to/
docker volume rm exchange-rates_postgres_data

# 3. Update the repo, start an empty Postgres (creates the roles) and restore BEFORE the API
git pull && ./generate-env.sh
docker compose --profile db up -d --wait
docker compose exec -T postgres pg_restore -U postgres -d exchange_rates --exit-on-error < exchange-rates.dump

# 4. Start the rest with the usual profiles
```

Redis 7.4 → 8 reads the existing volume with no extra steps, but you cannot go back to 7.4 with that data (it is a cache: it can be emptied).

---

## Optional external networks

| Variable | Default | Production |
|---|---|---|
| `EXTERNAL_DB_NETWORK_ENABLED` | `false` | `true` |
| `EXTERNAL_DB_NETWORK` | `<project>_database` | `database-stack_network` |
| `EXTERNAL_PROXY_NETWORK_ENABLED` | `false` | `true` |
| `EXTERNAL_PROXY_NETWORK` | `<project>_proxy` | `secure-reverse-proxy_network` |

With `*_ENABLED=false` the stack creates a local network with that name: no need to create "stub" networks by hand. With `true` the network must exist (start `database-stack` / `secure-reverse-proxy` first); `docker compose down` never removes it.

### Production with `database-stack` + `secure-reverse-proxy`

```bash
# overwrite.env
EXTERNAL_DB_NETWORK_ENABLED=true
EXTERNAL_DB_NETWORK=database-stack_network
EXTERNAL_PROXY_NETWORK_ENABLED=true
EXTERNAL_PROXY_NETWORK=secure-reverse-proxy_network
REST_API_DB_HOST=database-stack_postgres-db
REST_API_CACHE_IS_EXTERNAL=Y
REST_API_CACHE_HOST=database-stack_redis-cache
WEB_SITE_URL=https://tasas.example.com
```

```bash
./generate-env.sh
./generate_random_secrets.sh                       # Postgres roles, JWT, web tokens…
# secrets/redis_password.txt = Redis password of database-stack
./scripts/create-external-db-roles.sh              # once: DB + 4 roles in database-stack
docker compose up -d                               # profile '' → rest-api + web
```

In nginx-proxy-manager: API proxy host → `exchange-rates_traefik:8181`; web → `exchange-rates_traefik:3000`; management app → `exchange-rates_traefik:3001`. With NPM + Traefik in front, `REST_API_TRUSTED_PROXY_HOPS=2` (default); if the domain also goes through Cloudflare, `3`. Step-by-step first deployment: [playbook](.ai/playbooks/vps-first-deployment.md) (in Spanish). To update versions use `./deploy.sh` (see above), not `docker compose up`.

`create-external-db-roles.sh` is idempotent: running it again after rotating secrets only syncs the passwords.

---

## Variables

They all live in [`deployment/env_template.env`](deployment/env_template.env) (versioned, commented) and are overridden in `deployment/overwrite.env` (gitignored; examples in [`overwrite_template.env`](deployment/overwrite_template.env)). The most important ones:

| Variable | Default | Description |
|---|---|---|
| `COMPOSE_PROJECT_NAME` | `exchange-rates` | Prefix of containers, networks and volumes |
| `TIME_ZONE` | `America/Caracas` | TZ of all containers |
| `REST_API_IMAGE` | `fenixcoreenterprises/exchange-rates-api` | API image; include the host for another registry (`ghcr.io/…`) |
| `REST_API_IMAGE_TAG` | `0.0.028-alpine` | API tag (required, never `latest`) |
| `TRAEFIK_BIND_ADDRESS` | `127.0.0.1` | Host address where Traefik publishes the API, web and frontend ports |
| `REST_API_REPLICAS` | `1` | API replicas (`docker rollout` doubles them temporarily) |
| `REST_API_EXTERNAL_PORT` | `8181` | API host port (via Traefik) |
| `REST_API_TRUSTED_PROXY_HOPS` | `2` | Proxies in front of the API: 3 = Cloudflare + NPM + Traefik; 2 = NPM + Traefik; 1 = Traefik only |
| `REST_API_DB_HOST` | `postgres` | `postgres` (bundled) or `database-stack_postgres-db` |
| `REST_API_DB_USER` | `exchange_rates_app` | Empty = API without persistence |
| `REST_API_CACHE_IS_EXTERNAL` | `N` | `Y` to use Redis (`REST_API_CACHE_HOST`) |
| `WEB_IMAGE` | `fenixcoreenterprises/exchange-rates-web` | Web image; include the host for another registry |
| `WEB_IMAGE_TAG` | `0.0.010-alpine` | Web tag (`<release>-alpine` of `exchange-rates-web`) |
| `WEB_REPLICAS` | `1` | Web replicas |
| `WEB_EXTERNAL_PORT` | `8180` | Web host port (via Traefik) |
| `WEB_API_BASE_URL` | `http://traefik:8181` | API used by the Nuxt BFF (internal network, via Traefik) |
| `WEB_SITE_URL` | `http://localhost:8180` | Public URL (canonical, sitemap) |
| `FRONTEND_IMAGE` | `fenixcoreenterprises/exchange-rates-frontend` | Management app image |
| `FRONTEND_IMAGE_TAG` | `0.0.008-alpine` | Management app tag (`<release>-alpine` of `exchange-rates-frontend`) |
| `FRONTEND_EXTERNAL_PORT` | `8182` | Management app host port (via Traefik) |
| `FRONTEND_API_BASE_URL` | `http://rest-api:8181` | API used by its BFF (internal network, without Traefik) |
| `WEB_CAPTCHA_PROVIDER` / `WEB_CAPTCHA_SITE_KEY` | empty | `turnstile` or `recaptcha` |
| `WEB_ADSENSE_CLIENT` / `WEB_AD_SLOT_*` | empty | AdSense; empty = no ads |

---

## Secrets

Docker file-secrets in `deployment/secrets/<name>.txt`, mounted at `/run/secrets/<name>`. Never in `.env`.

| Secret | Generated | Use |
|---|---|---|
| `postgres_password` | ✅ | Admin of the bundled cluster |
| `postgres_migration_password` | ✅ | `exchange_rates_migration` role (DDL, DB owner) |
| `postgres_app_password` | ✅ | `exchange_rates_app` role (API CRUD) |
| `postgres_readonly_password` | ✅ | `exchange_rates_readonly` role (BI / reports) |
| `postgres_public_password` | ✅ | `exchange_rates_public` role (public tables) |
| `redis_password` | ✅ | Bundled Redis (or the `database-stack` one, by hand) |
| `redis_commander_password`, `pgadmin_password` | ✅ | `db-tools` UIs |
| `rest_api_jwt_secret` | ✅ | `/auth`, `/me` accounts (placeholder = disabled) |
| `rest_api_webhook_signing_key` | ✅ | Webhook signing (ADR 0013) |
| `rest_api_admin_api_token` | ✅ | Break-glass token for `/admin/*` |
| `web_internal_token` | ✅ | SSR → BFF without captcha |
| `web_session_password` | ✅ | Sealed "verified human" cookie |
| `frontend_session_password` | ✅ | Management app session cookie (placeholder = sign-in disabled) |
| `web_captcha_secret_key` | ✋ manual | Turnstile / reCAPTCHA secret |
| `rest_api_banxico_token` | ✋ manual | MX/Banxico provider (optional) |

- Postgres/Redis: the API and the official images read the file via `*_FILE`.
- The rest is exported from the file when the container starts; a value starting with `changeme` counts as empty, so the feature stays **disabled** instead of running with a weak value.
- **Rotation:** `./generate_random_secrets.sh` → choose the secret → `docker compose up -d --force-recreate <service>`. For Postgres roles in `database-stack`, run `./scripts/create-external-db-roles.sh` again. In the bundled Postgres, roles are only created on the first startup (empty volume).

---

## Validation

[`deployment-validate.yml`](.github/workflows/deployment-validate.yml) runs on every PR: shellcheck, services per profile, `rest-api`/`web`/`frontend` without `container_name` or `ports`, external networks, CPU/RAM limits × replicas (≤ 75 % of 12 GiB), standalone smoke test (`back` + `db`: 4 roles + migrations, via Traefik), zero-downtime rollout with 2 replicas under load, and pinned images existing in their registry.

```bash
cd deployment && ./scripts/check-resource-budget.sh -- --profile all --profile db
```

## License

BUSL-1.1 — see [`LICENSE`](LICENSE). Never add GPL/AGPL code.
