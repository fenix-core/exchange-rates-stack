# Spec 14 — Infraestructura, Docker Compose y Traefik

> **Decisión arquitectónica:** [ADR 0008](../decisions/0008-infrastructure.md). Single VPS Contabo Cloud VPS 20 + Cloudflare (registrar + DNS + R2 disponible) + Docker Compose + Traefik v3 + 2+ replicas + zero-downtime via `docker-rollout`. Imágenes: GHCR primary + Docker Hub mirror.

## Specs del VPS inicial

**Contabo Cloud VPS 20** — USD 6.72/mes (plan 12 meses):
- 6 vCPU Cores
- 12 GB RAM
- 100 GB NVMe (o 200 GB SSD a elegir)
- 300 Mbit/s port
- Traffic incoming ilimitado
- 2 snapshots incluidos
- Sin setup fee

**Recomendación de configuración inicial:** elegir **NVMe 100 GB** (más rápido en I/O para PostgreSQL) sobre SSD 200 GB. El histórico de `rates` no debería pasar 75 GB en los primeros 3-5 años; cuando se acerque al límite, migrar a Cloud VPS 30 (200 GB NVMe).

**OS recomendado:** Ubuntu 24.04 LTS (soporte hasta 2029, Docker apt repo oficial estable).

## Topología

```
┌─────────────────────────────────────────────────────────────┐
│                    Internet / clientes                       │
└────────────────────────────┬────────────────────────────────┘
                             │ DNS apunta a IP del VPS
                  ┌──────────▼──────────┐
                  │   Cloudflare        │  proxy mode ON
                  │   (DDoS, CDN, TLS   │  free tier
                  │    edge → origin)   │
                  └──────────┬──────────┘
                             │ HTTPS :443
                  ┌──────────▼──────────────────────────────┐
                  │           Contabo VPS 20                 │
                  │  ┌────────────────────────────────────┐  │
                  │  │  Traefik :80/:443                   │  │
                  │  │  - Let's Encrypt (auto)             │  │
                  │  │  - Docker provider (auto-discover)  │  │
                  │  │  - LB round-robin                   │  │
                  │  └─────────┬──────────────────┬────────┘  │
                  │            │                  │           │
                  │  ┌─────────▼─────┐  ┌────────▼────────┐   │
                  │  │ api (replica1)│  │ api (replica2)  │   │
                  │  │ healthcheck:  │  │ healthcheck:    │   │
                  │  │ /health/ready │  │ /health/ready   │   │
                  │  └───────┬───────┘  └────────┬────────┘   │
                  │          │                   │            │
                  │          └─────┬─────────────┘            │
                  │                ▼                          │
                  │  ┌──────────────────────────────────────┐ │
                  │  │  PostgreSQL 19  │  Redis 8           │ │
                  │  │  volume: pgdata │  volume: redisdata │ │
                  │  └──────────────────────────────────────┘ │
                  │                                           │
                  │  Observabilidad (opcional Fase 6):         │
                  │  Grafana + Prometheus + Loki + Tempo      │
                  └───────────────────────────────────────────┘
```

## Estructura de archivos en el repo

```
.
├── docker-compose.yaml            # production (referencia tags fijos)
├── docker-compose.dev.yaml        # local dev (override, hot-reload, ports expuestos)
├── docker-compose.observability.yaml  # opcional, Grafana stack
├── traefik/
│   ├── traefik.yaml               # config estática Traefik
│   └── dynamic/                   # configs dinámicas (middlewares, etc.)
├── deploy/
│   ├── deploy.sh                  # rolling update con docker-rollout
│   ├── backup.sh                  # backup PG + Redis al host externo
│   └── restore.sh                 # restore desde backup
└── .env.example                   # template (NUNCA committear .env real)
```

## `docker-compose.yaml` (producción)

```yaml
name: exchange-rates

services:

  traefik:
    image: traefik:v3.2
    container_name: traefik
    restart: unless-stopped
    command:
      - --providers.docker=true
      - --providers.docker.exposedbydefault=false
      - --providers.file.directory=/etc/traefik/dynamic
      - --providers.file.watch=true
      - --entrypoints.web.address=:80
      - --entrypoints.web.http.redirections.entrypoint.to=websecure
      - --entrypoints.web.http.redirections.entrypoint.scheme=https
      - --entrypoints.websecure.address=:443
      - --certificatesresolvers.letsencrypt.acme.email=${ACME_EMAIL}
      - --certificatesresolvers.letsencrypt.acme.storage=/letsencrypt/acme.json
      - --certificatesresolvers.letsencrypt.acme.tlschallenge=true
      - --metrics.prometheus=true
      - --metrics.prometheus.addrouterslabels=true
      - --accesslog=true
      - --log.level=INFO
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - traefik_letsencrypt:/letsencrypt
      - ./traefik/dynamic:/etc/traefik/dynamic:ro
    networks:
      - public

  api:
    # Docker Hub es el registry por defecto (ADR 0014). Si el repo publica en
    # otro registry (variables DOCKER_HUB_*), cambiar ${REGISTRY} en .env.
    image: ${REGISTRY:-docker.io/fenixcoreenterprises}/exchange-rates-api:${API_VERSION:-v0.1.0}
    restart: unless-stopped
    environment:
      PORT: 8181
      DATABASE_URL: ${DATABASE_URL}
      REDIS_URL: redis://redis:6379
      JWT_SECRET: ${JWT_SECRET}
      ALLOWED_ORIGINS: ${ALLOWED_ORIGINS}
      RUST_LOG: info,exchange_rate_api=debug
      TZ: America/Caracas
      SCHEDULER_ENABLED: "true"
    healthcheck:
      test: ["CMD", "wget", "-q", "--spider", "http://localhost:8181/health/ready"]
      interval: 10s
      timeout: 3s
      retries: 3
      start_period: 15s
    labels:
      - traefik.enable=true
      - traefik.http.routers.api.rule=Host(`api.dolaraldia.com`)
      - traefik.http.routers.api.entrypoints=websecure
      - traefik.http.routers.api.tls.certresolver=letsencrypt
      - traefik.http.services.api.loadbalancer.server.port=8181
      - traefik.http.services.api.loadbalancer.healthcheck.path=/health/ready
      - traefik.http.services.api.loadbalancer.healthcheck.interval=10s
      - traefik.docker.network=public
    deploy:
      replicas: 2
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    networks:
      - public
      - internal

  postgres:
    image: postgres:19-alpine
    container_name: postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - pgdata:/var/lib/postgresql
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER}"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:
      - internal

  redis:
    image: redis:8-alpine
    container_name: redis
    restart: unless-stopped
    command:
      - redis-server
      - --appendonly
      - "yes"
      - --maxmemory
      - 512mb
      - --maxmemory-policy
      - allkeys-lru
    volumes:
      - redisdata:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 3s
      retries: 5
    networks:
      - internal

volumes:
  traefik_letsencrypt:
  pgdata:
  redisdata:

networks:
  public:
    name: public
  internal:
    name: internal
    internal: true   # sin acceso a internet desde aquí (PG/Redis aislados)
```

**Notas:**
- `deploy.replicas: 2` — funciona con `docker compose up --scale api=2` o nativamente con compose v2.20+. Para asegurar, lanzar siempre con `--scale api=2`.
- `networks.internal.internal: true` — PG y Redis no son alcanzables desde fuera del host ni desde Traefik directamente. Solo el `api` tiene ambas redes.
- `traefik.docker.network=public` — Traefik enruta al servicio en la red `public` (no a la `internal`).
- `image` referencia Docker Hub con tag fijo (`v0.1.0`), no `latest`. Evita pulls accidentales.

## `docker-compose.dev.yaml` (override local)

```yaml
name: exchange-rates

services:

  api:
    build:
      context: .
      dockerfile: docker/debian.Dockerfile
    image: exchange-rates-api:dev
    ports:
      - "8181:8181"     # exponer al host para curl directo
    environment:
      RUST_LOG: debug
      JWT_SECRET: dev-secret-change-me-32-bytes-min
    deploy:
      replicas: 1       # 1 en dev, 2+ en prod

  postgres:
    ports:
      - "5432:5432"     # exponer para debugging con psql

  redis:
    ports:
      - "6379:6379"     # exponer para debugging con redis-cli
```

Uso local:
```bash
docker compose -f docker-compose.yaml -f docker-compose.dev.yaml up -d
```

## Configuración Traefik (`traefik/traefik.yaml`)

Si preferís archivo en lugar de CLI args, equivalente al `command:` arriba:

```yaml
api:
  dashboard: true
  insecure: false   # no exponer dashboard sin auth en prod

entryPoints:
  web:
    address: ":80"
    http:
      redirections:
        entryPoint:
          to: websecure
          scheme: https
  websecure:
    address: ":443"

providers:
  docker:
    exposedByDefault: false
    network: public
    watch: true
  file:
    directory: /etc/traefik/dynamic
    watch: true

certificatesResolvers:
  letsencrypt:
    acme:
      email: ${ACME_EMAIL}
      storage: /letsencrypt/acme.json
      tlsChallenge: {}

metrics:
  prometheus:
    addRoutersLabels: true

accessLog: {}
log:
  level: INFO
```

## Middleware útil (`traefik/dynamic/middlewares.yaml`)

```yaml
http:
  middlewares:
    rate-limit:
      rateLimit:
        average: 100
        burst: 50
    secure-headers:
      headers:
        sslRedirect: true
        forceSTSHeader: true
        stsSeconds: 31536000
        stsIncludeSubdomains: true
        contentTypeNosniff: true
        browserXssFilter: true
        referrerPolicy: "strict-origin-when-cross-origin"
        contentSecurityPolicy: "default-src 'self'"
    compress:
      compress: {}
```

Aplicar a un servicio vía label:
```yaml
labels:
  - traefik.http.routers.api.middlewares=secure-headers@file,compress@file,rate-limit@file
```

## Deploy script (`deploy/deploy.sh`)

```bash
#!/usr/bin/env bash
set -euo pipefail

NEW_VERSION="${1:?uso: ./deploy.sh <version>, ej: v0.1.1}"

echo "==> Deploying API version $NEW_VERSION"

# 1. Update tag en .env
sed -i.bak "s/^API_VERSION=.*/API_VERSION=$NEW_VERSION/" .env

# 2. Pull nueva imagen
docker compose pull api

# 3. Rolling update (requiere docker-rollout instalado)
if command -v docker-rollout &> /dev/null; then
    docker rollout api
else
    echo "==> docker-rollout no instalado, usando fallback manual"
    docker compose up -d --no-deps --scale api=4 --no-recreate api
    echo "==> Esperando 30s para que las nuevas instancias pasen healthcheck..."
    sleep 30
    docker compose up -d --no-deps --scale api=2 api
fi

# 4. Verificar
echo "==> Verificando health endpoint..."
sleep 5
if curl -fsS https://api.dolaraldia.com/health/ready > /dev/null; then
    echo "✓ Deploy exitoso, $NEW_VERSION corriendo"
else
    echo "✗ Health check falló, revisar logs:"
    docker compose logs --tail 50 api
    exit 1
fi
```

Instalar `docker-rollout` (recomendado):
```bash
mkdir -p ~/.docker/cli-plugins
curl -L https://raw.githubusercontent.com/Wowu/docker-rollout/main/docker-rollout \
     -o ~/.docker/cli-plugins/docker-rollout
chmod +x ~/.docker/cli-plugins/docker-rollout
```

## Backup script (`deploy/backup.sh`)

```bash
#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="/var/backups/exchange-rates"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
mkdir -p "$BACKUP_DIR"

# PostgreSQL
docker compose exec -T postgres pg_dumpall -U "$POSTGRES_USER" \
    | gzip > "$BACKUP_DIR/pg_$TIMESTAMP.sql.gz"

# Redis (snapshot RDB)
docker compose exec -T redis redis-cli BGSAVE
sleep 5
docker cp $(docker compose ps -q redis):/data/dump.rdb "$BACKUP_DIR/redis_$TIMESTAMP.rdb"

# Retención: mantener últimos 30 días
find "$BACKUP_DIR" -type f -mtime +30 -delete

# Sync a almacenamiento externo (rsync a otro VPS, o S3-compatible si surge)
# rsync -az "$BACKUP_DIR/" backup-host:/backups/exchange-rates/
```

Cron host (no en container):
```cron
0 2 * * * /opt/exchange-rates/deploy/backup.sh >> /var/log/backup.log 2>&1
```

## DNS Cloudflare

Records mínimos:
- `api.dolaraldia.com` → A → IP del VPS — **proxied (orange cloud)**
- `dolaraldia.com` → A → IP del VPS — proxied
- `www.dolaraldia.com` → CNAME → `dolaraldia.com` — proxied

SSL/TLS mode en Cloudflare: **Full (Strict)** — Cloudflare valida el cert de Let's Encrypt en el origen.

Page Rules / Cache Rules útiles:
- `api.dolaraldia.com/v1/public/widget/*` — Edge Cache TTL 5 min (CDN cachea respuestas).
- `api.dolaraldia.com/openapi.json` — Edge Cache TTL 1h.
- `api.dolaraldia.com/*` — Bypass cache (la API maneja su propio Cache-Control).

## Variables de entorno (`.env.example`)

```
# Container registry (default: Docker Hub — ADR 0014; GHCR solo opt-in)
REGISTRY=docker.io/fenixcoreenterprises

# API version (semver tag inmutable, NO usar 'latest' en prod)
API_VERSION=v0.1.0

# DB
POSTGRES_USER=exchange_rates
POSTGRES_PASSWORD=<random 32 bytes>
POSTGRES_DB=exchange_rates
DATABASE_URL=postgres://exchange_rates:<password>@postgres:5432/exchange_rates

# Auth
JWT_SECRET=<random 64 bytes>

# Traefik / Let's Encrypt
ACME_EMAIL=ops@dolaraldia.com

# CORS
ALLOWED_ORIGINS=https://dolaraldia.com,https://www.dolaraldia.com

# Cloudflare R2 (opcional, para futuro: snapshots backup, dumps B2B)
# R2_ACCOUNT_ID=
# R2_ACCESS_KEY_ID=
# R2_SECRET_ACCESS_KEY=
# R2_BUCKET=exchange-rates-backups
```

## CI: build y push a Docker Hub

> Decisión: [ADR 0014](../decisions/0014-container-registry-docker-hub.md) (supersede el "GHCR primary + Docker Hub mirror" del ADR 0008). En repos privados GHCR consume storage pago de GitHub Packages, por eso queda solo como opt-in.

Workflow real: [`.github/workflows/publish.yaml`](https://github.com/fenix-core/exchange-rates-api/blob/main/.github/workflows/publish.yaml).

- **Trigger:** `release: published`. Primero reutiliza `ci.yaml` (`workflow_call`): una imagen solo sale de código que pasó CI.
- **Registry:** Docker Hub. El job se salta si faltan las credenciales (en `exchange-rates-web` falla explícitamente, que es el comportamiento recomendado por ADR 0014).
- **Variantes y tags** (`linux/amd64`, una imagen por tag):
  - Debian → `vX.Y.Z` + `latest`
  - Alpine (musl estático) → `vX.Y.Z-alpine` + `alpine`
  - Prereleases: solo el tag de versión, nunca `latest`/`alpine`.
- **Cache de capas:** `type=gha`, calentado en `main` por `docker.yaml` (build sin push en cada PR que toca Dockerfiles o dependencias).

**Configuración en GitHub** (Settings → Secrets and variables → Actions):

| Nombre | Tipo | Valor |
|---|---|---|
| `DOCKER_HUB_USERNAME` | variable | `fenixcoreenterprises` |
| `DOCKER_HUB_REPOSITORY` | variable | `fenixcoreenterprises/exchange-rates-api` |
| `DOCKER_HUB_REGISTRY` | variable | `https://index.docker.io/v1/` — solo endpoint de login, no prefijo de imagen |
| `DOCKER_HUB_TOKEN` | secreto | Access Token de Docker Hub (no la contraseña) |

**Resultado por release** (ej. `v1.2.3`): `fenixcoreenterprises/exchange-rates-api:v1.2.3`, `:latest`, `:v1.2.3-alpine`, `:alpine`.

Producción referencia el tag exacto (`v1.2.3`), nunca `latest`.

## Cloudflare R2 (cuenta lista, uso futuro)

R2 está en el plan **gratis para activar la cuenta** ahora aunque no se use:
- 10 GB storage / mes — alcanza para backups PG (~5 GB) o snapshots.
- 1M Class A operations / mes (writes) — backups diarios consumen <100/mes.
- 10M Class B operations / mes (reads).
- **Egress = $0** — clave para entregar dumps CSV/Parquet sin cobrar bandwidth.

**Pasos para tener listo (sin uso):**
1. Activar R2 en Cloudflare dashboard → R2 Object Storage → Enable.
2. Crear bucket `exchange-rates-backups` (privado).
3. Crear API token con permiso `Object Read & Write` en ese bucket.
4. Guardar credenciales (`R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`) en password manager — NO en `.env` hasta que se use.

**Cuándo activar uso real:**
- **Fase 1-3:** rsync local backup script ([`backup.sh`](#backup-script-deploybackupsh)) hacia otro VPS o NAS.
- **Fase 6:** migrar backup remoto a R2 vía `aws s3 sync` (R2 es S3-compatible) o `rclone`.
- **Cuando arranque data licensing B2B:** servir dumps CSV/Parquet desde R2 con egress $0 (vs Contabo bandwidth limited).

## Tuning del VPS para 12 GB RAM

### PostgreSQL (`postgresql.conf` overrides)

```conf
shared_buffers = 1GB            # ~25% de RAM disponible para PG
effective_cache_size = 3GB      # estimado de OS cache
work_mem = 16MB                 # por sort/hash, conservador
maintenance_work_mem = 256MB
max_connections = 50            # con sqlx pool de 10 + admin tools
wal_buffers = 16MB
checkpoint_completion_target = 0.9
random_page_cost = 1.1          # NVMe es rápido
effective_io_concurrency = 200  # NVMe puede paralelizar
```

Aplicar via volumen montado en `/etc/postgresql/postgresql.conf` o `command:` del compose.

### Redis (en compose)

```yaml
command:
  - redis-server
  - --appendonly yes
  - --maxmemory 512mb
  - --maxmemory-policy allkeys-lru
  - --save 900 1
  - --save 300 10
```

### Límites por contenedor (opcional, recomendado)

```yaml
api:
  deploy:
    resources:
      limits:
        memory: 512M
        cpus: '1.0'

postgres:
  deploy:
    resources:
      limits:
        memory: 4G
        cpus: '2.0'
```

## Checklist primer deploy

- [ ] DNS records en Cloudflare creados y proxied (orange cloud).
- [ ] VPS Contabo Cloud VPS 20 provisionado con Ubuntu 24.04 LTS.
- [ ] Acceso SSH con clave (no password); `ufw` habilitado: 22, 80, 443.
- [ ] Hostname y timezone configurados.
- [ ] Docker Engine + Docker Compose v2 instalados desde apt oficial.
- [ ] `docker-rollout` plugin instalado.
- [ ] Repo clonado en `/opt/exchange-rates`.
- [ ] `.env` poblado con secretos reales generados con `openssl rand -base64 32` (NO commit).
- [ ] PostgreSQL `postgresql.conf` con tuning de 12GB aplicado.
- [ ] Redis con `maxmemory 512mb` configurado.
- [ ] Resource limits por contenedor aplicados.
- [ ] `docker compose pull` completa sin errores.
- [ ] `docker compose up -d --scale api=2` levanta todo.
- [ ] `curl https://api.dolaraldia.com/health/ready` devuelve 200.
- [ ] Cert Let's Encrypt emitido (verificar `traefik_letsencrypt` volumen).
- [ ] Backup cron configurado y ejecutado al menos una vez.
- [ ] Test de restore en VPS de staging (o local) verificado.
- [ ] Snapshot manual del VPS desde panel Contabo (incluido en plan, 2 disponibles).

## Skills aplicables

- [`traefik`](https://github.com/fenix-core/exchange-rates-api/blob/main/.agents/skills/traefik/SKILL.md) — configuración Traefik (skill es K8s-céntrico, adaptar a Docker labels).
- [`docker-expert`](https://github.com/fenix-core/exchange-rates-api/blob/main/.agents/skills/docker-expert/SKILL.md) — Compose, networking, volumes, healthchecks.

## Referencias

- ADR base: [`0008-infrastructure.md`](../decisions/0008-infrastructure.md).
- Política tooling: [`0007-only-free-tools.md`](../decisions/0007-only-free-tools.md).
- Tool: [docker-rollout](https://github.com/Wowu/docker-rollout).
- Traefik docs: https://doc.traefik.io/traefik/v3.0/.
