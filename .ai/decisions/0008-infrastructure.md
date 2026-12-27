# ADR 0008 — Infraestructura, deployment y zero-downtime

- **Status:** Aceptado (parcialmente superseded por [ADR 0010](0010-proxy-two-tier.md) y [ADR 0014](0014-container-registry-docker-hub.md))
- **Fecha:** 2026-05-02

> **Nota 2026-05-20:** la decisión "Traefik v3 como reverse proxy único del VPS" fue superseded por [ADR 0010](0010-proxy-two-tier.md), que adopta un modelo de 2 capas (NPM al borde + Traefik per-stack). El resto del ADR sigue vigente: Contabo VPS 20, Cloudflare DNS/R2, docker-compose, 2+ réplicas.

> **Nota 2026-10-12:** la decisión "GHCR primary + Docker Hub mirror" fue superseded por [ADR 0014](0014-container-registry-docker-hub.md): **Docker Hub es el registry por defecto** y GHCR queda solo como opt-in, porque en repos privados GHCR consume storage pago de GitHub Packages.

## Contexto

Necesitamos definir el modelo de hosting, networking, replicación y deploy para producción inicial. Constraints:
- Política [ADR 0007](0007-only-free-tools.md): solo OSS y servicios free-tier.
- Cero costo recurrente más allá de VPS y dominio.
- Capacidad de actualizar el binario sin downtime perceptible para clientes.
- Setup operable por una sola persona (sin cluster Kubernetes).

## Decisión

### Hosting y red

| Capa | Elección |
|---|---|
| **Compute** | **Contabo Cloud VPS 20** — USD 6.72/mes (12 meses), 6 vCPU, 12 GB RAM, 100 GB NVMe (o 200 GB SSD), 300 Mbit/s, traffic incoming ilimitado, 2 snapshots incluidos, sin setup fee. |
| **Registrar dominio** | **Cloudflare Registrar** — precios "at-cost" sin markup (.com ~USD 10.46/año). Renueva al mismo precio. |
| **DNS** | Cloudflare (free tier permanente) — auto-incluido al registrar el dominio en Cloudflare. |
| **TLS / cert** | Let's Encrypt — auto vía reverse proxy (ver decisión "Reverse proxy" abajo). Renovación 60 días. |
| **CDN / DDoS** | Cloudflare proxy mode habilitado para el dominio público (free tier). |
| **Object storage / S3** | **Cloudflare R2.** Free tier: 10 GB storage + 1M Class A ops + 10M Class B ops/mes. **Egress = $0** (ventaja vs S3/B2). Cuenta activada desde el inicio (gratis), uso real cuando surja: snapshots backup, dumps CSV/Parquet de data licensing B2B (Fase 6), assets estáticos. |
| **Container registry** | ~~GHCR (primary) + Docker Hub (mirror público).~~ **Superseded por [ADR 0014](0014-container-registry-docker-hub.md): Docker Hub por defecto, GHCR opt-in.** Texto original: CI buildea una vez y pushea a ambos. App pull desde GHCR (más rápido + sin rate-limit). Docker Hub para discoverability pública. |
| **Reverse proxy / LB** | **Traefik v3** con Docker provider (auto-discovery vía labels), Let's Encrypt builtin, métricas Prometheus nativas, middlewares declarativos. |

### Capacity planning estimado (VPS 20)

| Servicio | RAM | vCPU | Disco |
|---|---|---|---|
| Traefik | ~50 MB | 0.1 | <100 MB |
| API (×2 replicas) | ~150 MB c/u | 0.5 c/u | binary ~30 MB |
| PostgreSQL 16 | 2-3 GB (shared_buffers 1 GB) | 1-2 | crece con histórico |
| Redis 7 | 512 MB max (config) | 0.3 | ~100 MB AOF |
| Grafana stack (opcional Fase 6) | 1-2 GB | 0.5-1 | ~1 GB logs/métricas |
| **Subtotal Fase 1-3** | ~3-4 GB | ~2.5 vCPU | ~5 GB |
| **Subtotal Fase 6 con observabilidad** | ~5-6 GB | ~3.5 vCPU | ~10 GB |
| **Headroom restante (de 12 GB / 6 vCPU / 100 GB)** | ~6-7 GB | ~2.5 vCPU | ~85-90 GB |

**Proyección de disco para `rates`:** 100M filas × ~500 bytes = ~50 GB. Sumado a índices (~20 GB) y WAL/sistema, una proyección 5 años deja ~75 GB usados de los 100 GB. **Migrar a VPS 30 (200 GB NVMe) cuando se llegue a ~70% de uso de disco** (~70 GB) — proyectado entre Fase 5 y Fase 6 según volumen real.

### Cuándo upgrade a VPS 30 o superior

Triggers para reconsiderar el tier:
- **CPU sostenida > 70%** durante 1h (no spike puntual) → upgrade.
- **RAM swap > 0** consistentemente → upgrade.
- **Disco > 70% usado** → upgrade o agregar disco extra.
- **Latencia p95 endpoint cacheado > SLO 50ms** sin causa identificable en código → upgrade o agregar replicas en otro VPS.

Cloud VPS 30 como siguiente escalón: USD 13.44/mes, 8 vCPU AMD EPYC, 24 GB RAM, 200 GB NVMe, 600 Mbit/s, 3 snapshots.

### Orquestación y replicación

| Capa | Elección |
|---|---|
| **Runtime** | Docker + Docker Compose (no Swarm, no Kubernetes) |
| **Replicas API** | Mínimo 2 instancias del servicio `api` corriendo simultáneamente |
| **Reverse proxy / LB** | Traefik v3 con Docker provider (auto-discovery vía labels) |
| **Health checks** | Endpoint `/health/ready` (chequea DB + Redis) — Traefik enruta solo a instancias healthy |

### Stack completo en el VPS

- 1 instancia de **Traefik** (puerto 80/443 al host, reverse proxy de todo lo demás).
- 2+ replicas del **API** (Axum binary, Docker image) — escalables vía `docker compose up --scale api=N`.
- 1 instancia de **PostgreSQL 16** (datos persistentes en volumen Docker).
- 1 instancia de **Redis 7** (cache, datos persistentes con AOF habilitado).
- 1 instancia (opcional Fase 6) del stack de observabilidad: **Grafana + Prometheus + Loki + Tempo** o subset.

### Zero-downtime deploys

Estrategia **rolling update con `docker-rollout`** (CLI OSS para compose):

```bash
# Tras hacer push de imagen nueva:
docker compose pull api
docker rollout api
```

`docker-rollout` (https://github.com/Wowu/docker-rollout):
1. Levanta una replica nueva (con la imagen recién pulled).
2. Espera a que pase healthcheck (`/health/ready`).
3. Traefik la incluye automáticamente en el LB pool.
4. Mata una replica vieja.
5. Repite hasta reemplazar todas.

Resultado: durante el deploy hay siempre ≥2 instancias healthy sirviendo tráfico.

**Alternativa sin tool extra** (si `docker-rollout` no disponible):
```bash
docker compose pull api
docker compose up -d --no-deps --scale api=4 --no-recreate api  # scale up
sleep 30                                                          # wait healthy
docker compose up -d --no-deps --scale api=2 api                 # drop old
```

## Alternativas consideradas

### Reverse proxy: Traefik v3 vs nginx-proxy + acme-companion

**Decisión: Traefik v3.** Razones:
- Métricas Prometheus nativas (importantes para observabilidad Fase 6).
- Middlewares declarativos OOTB (rate-limit, secure-headers, compress, retry, circuit-breaker) sin configurar Nginx custom.
- Auto-discovery con labels Docker es ergonómico para `--scale api=N`.
- Skill [`traefik`](https://github.com/fenix-core/exchange-rates-api/blob/main/.agents/skills/traefik/SKILL.md) ya instalado.
- Dashboard web built-in (útil en debugging operacional).

**nginx-proxy + acme-companion** quedaba como alternativa más simple (solo env vars, footprint 20% menor) — descartado porque para alcanzar paridad de features (Prometheus + middlewares) requeriría exporters y configs custom adicionales, perdiendo la simplicidad inicial.

**Reconsiderar Traefik si:** se vuelve complicado de operar, o si en Fase 6 las métricas Prometheus se obtienen mejor desde otra fuente. Caddy queda como Plan C.

### Container registry: GHCR primary + Docker Hub mirror

> **Superseded por [ADR 0014](0014-container-registry-docker-hub.md)** (2026-10-12). Se conserva el texto original como historial.

**Decisión: publicar en ambos vía CI.** GHCR es el primary (la app pull desde ahí), Docker Hub es mirror público para discoverability.

Razones:
- **GHCR primary** — sin rate limit en pulls (Docker Hub limita 100 pulls/6h anónimas, 200 autenticadas), integración nativa con GitHub Actions (token automático), mismo origen del código fuente.
- **Docker Hub mirror** — mayor reach: gente que busca "exchange-rates-api" va a Docker Hub primero. Aporta visibilidad sin costo (free tier público ilimitado).
- **CI workflow** buildea **una vez** y pushea a ambos registries. Tags semver iguales (`v1.2.3` + `latest`).

`docker-compose.yaml` en producción referencia GHCR vía variable:
```yaml
api:
  image: ${REGISTRY:-ghcr.io/edwinbetanc0urt}/exchange-rates-api:${API_VERSION}
```

Si en algún momento GHCR cae o se vuelve problemático, basta cambiar `REGISTRY=docker.io/<usuario>` en `.env` y `docker compose pull` para fallback inmediato.

### Kubernetes (k3s o full)

**Rechazado.** Overkill para 1 VPS y 2-5 servicios. Operacionalmente caro (etcd, networking CNI, certificados internos). Reconsiderar cuando: (a) escalemos a 3+ VPS, (b) necesitemos auto-scaling, (c) tengamos más de 10 servicios.

### Docker Swarm

**Rechazado.** Modo "swarm" de Docker permitiría rolling updates nativos (`deploy.update_config`), pero swarm está en feature-freeze de facto desde 2019. Compose plain + reverse proxy + `docker-rollout` da el mismo resultado con menos abstracciones.

### Caddy

**Considerado.** También hace TLS automático con Let's Encrypt y es más simple. Pero tanto Traefik como nginx-proxy tienen mejor integración con Docker labels nativos. Caddy queda como Plan C si los dos finalistas se complican.

### Cloudflare Tunnel (cloudflared)

**Considerado.** Permite exponer el VPS sin abrir puertos públicos (todo va por Cloudflare → Tunnel → host). Excelente para seguridad. **No descartado** — podría adoptarse sin cambiar el reverse proxy interno. Evaluar en Fase 3 cuando tengamos auth en producción.

### Registrar dominio: GoDaddy / Namecheap / otros

**Rechazado.** Cloudflare Registrar tiene precios at-cost (sin markup) — siempre más barato. GoDaddy/Namecheap tienen markup en renovaciones (típico aumento al 2do año). Como ya usamos Cloudflare DNS, mantener todo en un solo proveedor reduce overhead operacional.

### VPS más grande / cloud

**Rechazado por ahora.** Contabo VPS 20 es suficiente para 2-3k req/s sostenido en endpoint cacheado más PG + Redis modestos. AWS/GCP/Azure ~5-10x más caro para specs equivalentes. Reconsiderar cuando: (a) saturación CPU/RAM regular, (b) necesitemos redundancia geográfica, (c) ingresos justifiquen el costo.

## Consecuencias

### Positivas
- **Costo total infra ≈ USD 7-8/mes:**
  - Contabo Cloud VPS 20: **USD 6.72/mes** (plan 12 meses)
  - Cloudflare Registrar (.com): **~USD 0.87/mes** (USD 10.46/año amortizado)
  - Cloudflare DNS + proxy + R2 free tier: **USD 0**
  - Container registry (GHCR o Docker Hub público): **USD 0**
  - GitHub Actions (build/CI): **USD 0** (free tier alcanza)
  - Backup externo (rsync a otro servidor o R2 free 10GB): **USD 0**
- Setup reproducible con un solo `docker compose up -d`.
- Zero-downtime deploys sin Kubernetes.
- TLS automático sin tocar certs manualmente.
- Cloudflare al frente da DDoS protection gratis y latencia mejorada (anycast).
- Operable por 1 persona sin training en orquestadores complejos.

### Negativas
- **Single point of failure:** 1 VPS = si el host muere, downtime hasta restore. Mitigación: backups frecuentes de DB + Docker images en registry; restore automatizado vía script; tiempo objetivo de recuperación < 30 min.
- **No escala horizontal entre nodos:** todas las replicas viven en el mismo VPS. Si el VPS se queda chico, hay que migrar a multi-host (Swarm o k3s) — refactor mediano.
- **Stateful services (PG, Redis) sin replicación:** un crash de PG = pérdida hasta el último backup. Mitigación: WAL archiving, snapshots cada 6h, restore tested mensualmente.

### Mitigaciones de single-VPS
1. **Backups DB:** `pg_basebackup` + WAL archiving a almacenamiento externo (rsync a otro VPS barato, o si llegan ingresos, agregar Cloudflare R2 que es free tier).
2. **Image registry:** Docker Hub (ver [ADR 0014](0014-container-registry-docker-hub.md)); GHCR solo opt-in.
3. **Monitoring uptime:** Upptime free desde GitHub Actions (chequea el `/health/live` cada 5 min).
4. **Runbook recovery:** documentar en `playbooks/disaster-recovery.md` los pasos para reconstruir desde cero en un VPS limpio (~estimado 30 min con todo automatizado).

## Reglas operativas

1. **Toda imagen producción** se publica primero al registry (Docker Hub, [ADR 0014](0014-container-registry-docker-hub.md)) antes de deploy. Nunca deploy con imágenes locales no versionadas.
2. **Tags:** semver (`v1.2.3`) + `latest`. El compose en producción referencia un tag fijo, no `latest`.
3. **Healthcheck obligatorio** para todo servicio detrás de Traefik. Sin healthcheck, Traefik no sabe cuándo enrutar.
4. **Traefik labels** — toda spec de servicio público debe incluir el set canónico (ver [`spec 14-infrastructure.md`](../specs/14-infrastructure.md)).
5. **Backups DB diarios** automatizados con cron del host. Test de restore mensual obligatorio.
6. **Cloudflare proxy mode** activo para todos los hostnames públicos.
7. **Secrets** vía `.env` no committeado (gestión: `pass`, `sops`, o variables de GitHub Actions para CI). Nunca hardcoded en compose.

## Referencias

- Setup completo y configs: [`spec 14-infrastructure.md`](../specs/14-infrastructure.md).
- Política tooling: [ADR 0007](0007-only-free-tools.md).
- Skill: [`traefik`](https://github.com/fenix-core/exchange-rates-api/blob/main/.agents/skills/traefik/SKILL.md) (referencia para configs).
- Tool: [docker-rollout](https://github.com/Wowu/docker-rollout) — instalación opcional, recomendada.
