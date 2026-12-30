Español | [English](./README.md)

# exchange-rates-stack

Repo de despliegue (Docker Compose) del ecosistema de tasas de cambio:

| Servicio | Imagen | Repo |
|---|---|---|
| `rest-api` (back) | `fenixcoreenterprises/exchange-rates-api` (configurable: `REST_API_IMAGE`) | [`exchange-rates-api`](https://github.com/fenix-core/exchange-rates-api) |
| `web` (portal público) | `fenixcoreenterprises/exchange-rates-web` (configurable: `WEB_IMAGE`) | [`exchange-rates-web`](https://github.com/fenix-core/exchange-rates-web) |
| `frontend` (app de gestión, opcional) | `fenixcoreenterprises/exchange-rates-frontend` (configurable: `FRONTEND_IMAGE`) | [`exchange-rates-frontend`](https://github.com/fenix-core/exchange-rates-frontend) |
| `traefik` (proxy interno) | `traefik:v3.8.3` | — |
| `postgres`, `redis` (db, opcionales) | `postgres:19.0-alpine3.25`, `redis:8.12.2-alpine3.23` | — |
| `pgadmin`, `redis-commander` (opcionales) | `dpage/pgadmin4`, `redis-commander` | — |

Se integra opcionalmente con [`database-stack`](https://github.com/fenix-core/database-stack) (Postgres/Redis compartidos) y [`secure-reverse-proxy`](https://github.com/fenix-core/secure-reverse-proxy) (nginx-proxy-manager con TLS), uniéndose a sus redes. Sin ellos corre standalone.

También es el **hub** del ecosistema: el roadmap, los checklists y las decisiones comunes están en [`.ai/`](.ai/README.md).

---

## Arranque rápido

```bash
cd deployment
cp overwrite_template.env overwrite.env     # editar solo lo necesario
./generate-env.sh                           # env_template.env + overwrite.env → .env
./generate_secrets.sh                       # crea secrets/*.txt con placeholders
./generate_random_secrets.sh                # valores aleatorios fuertes (menú; "a" = todos)

# Standalone: base de datos y cache embebidas + API + web
docker compose --profile all --profile db up -d
```

- API: `http://localhost:8181/v1/ve/bcv`
- Web: `http://localhost:8180/ve`

---

## Perfiles

| Profile | Servicios | Cuándo usarlo |
|---|---|---|
| _(default, sin flag)_ | `rest-api`, `web`, `traefik` | Despliegue normal: apps contra Postgres/Redis externos (o sin persistencia) |
| `all` | `rest-api`, `web`, `traefik` | Alias explícito del default; se compone con `db` / `db-tools` |
| `back` · `backend` · `api` | `rest-api`, `traefik` | Solo el backend |
| `front` · `frontend` · `web` | `web`, `traefik` | Solo el portal público (apuntando a una API en otro lado con `WEB_API_BASE_URL`) |
| `admin` | `frontend`, `traefik` | App de gestión; combinar con los demás (`--profile all --profile admin`) |
| `worker` | `rest-api-worker` | Trabajos de fondo de la API (scheduler + webhooks) en un proceso aparte; combinar con los demás y fijar `REST_API_APP_ROLE=api` (ver abajo) |
| `db` | `postgres`, `redis` | Base de datos y cache embebidas (local / standalone) |
| `postgres` | `postgres` | Solo Postgres embebido |
| `cache` | `redis` | Solo Redis embebido |
| `db-tools` | `pgadmin`, `redis-commander` | UIs de administración (combinar con `db`) |

Pasar un `--profile` desactiva el default: para API + BD embebida usar `--profile back --profile db`, o `--profile all --profile db` para todo.

`rest-api` espera a que `postgres` y `redis` estén sanos **solo si** están activos (`depends_on … required: false`); así no arranca sin persistencia por una carrera de inicio.

`traefik` acompaña siempre a `rest-api` / `web` / `frontend`: es el único que publica puertos (ver abajo).

### API y worker separados (`APP_ROLE`)

Por defecto (`REST_API_APP_ROLE=all`) cada réplica de `rest-api` sirve HTTP **y** corre el scheduler y el dispatcher de webhooks; con 2+ réplicas esos trabajos se repiten (los locks evitan fetches o envíos duplicados, pero es trabajo de más). Para escalar solo el HTTP:

```bash
# overwrite.env
REST_API_APP_ROLE=api        # rest-api: solo HTTP, SSE y uso de API keys
REST_API_REPLICAS=2
```

y desplegar con `./deploy.sh rest-api <tag>`: con `api` levanta/recrea además `rest-api-worker` (`APP_ROLE=worker`, una réplica, sin Traefik; su HTTP expone solo `/health/*`). Requiere base de datos: sin ella el worker no arranca. A mano: `docker compose --profile all --profile worker up -d`. Con `api` y sin worker no se programan fetches ni se envían webhooks.

El profile `frontend` es un alias histórico de `web`; la app de gestión (servicio `frontend`) se activa con `admin` y no entra en el default ni en `all`.

---

## Proxy interno (Traefik) — ADR 0010

Modelo de dos capas: **nginx-proxy-manager** (`secure-reverse-proxy`) al borde con TLS → **Traefik de este stack** → réplicas de `rest-api` / `web`.

```
Internet ─► NPM (TLS, subdominios) ─► exchange-rates_traefik:8181 ─► rest-api-1, rest-api-2…
                                    └► exchange-rates_traefik:3000 ─► web-1…
                                    └► exchange-rates_traefik:3001 ─► frontend-1 (profile admin)
```

- Traefik descubre las réplicas por **labels Docker** y solo mira contenedores de este proyecto compose (`com.docker.compose.project`). Una réplica entra al pool cuando su healthcheck pasa y sale cuando falla.
- `rest-api`, `web` y `frontend` **no tienen `container_name` ni `ports`**: así `docker rollout` puede correr la versión vieja y la nueva en paralelo. La CI lo exige.
- Traefik publica `REST_API_EXTERNAL_PORT`, `WEB_EXTERNAL_PORT` y `FRONTEND_EXTERNAL_PORT` **solo en `TRAEFIK_BIND_ADDRESS`** (`127.0.0.1` por defecto): accesible desde el host, no desde internet. NPM entra por la red del proxy.
- Conserva el `X-Forwarded-For` de NPM y agrega su salto: con NPM delante la API usa `REST_API_TRUSTED_PROXY_HOPS=2` (default); accediendo directo al Traefik (localhost), `1`.
- El BFF de la web llama a la API por `http://traefik:8181` (`WEB_API_BASE_URL`), así sigue respondiendo durante un rollout de la API.
- El BFF de `frontend` llama directo a `http://rest-api:8181` (`FRONTEND_API_BASE_URL`): pasar por Traefik agregaría un salto y la API aplicaría el límite de login a la IP del proxy, no a la del visitante. A cambio, puede fallar alguna petición suelta durante un rollout de la API.
- Réplicas en régimen normal: `REST_API_REPLICAS` / `WEB_REPLICAS` (default `1`; ADR 0008 apunta a 2 para la API). `frontend` corre siempre con una (ADR 0002 de su repo).

---

## Deploy sin downtime (`deploy.sh` + docker-rollout)

Requisito una vez por host: el plugin [`docker-rollout`](https://github.com/wowu/docker-rollout) (MIT).

```bash
mkdir -p ~/.docker/cli-plugins
curl -fsSL https://raw.githubusercontent.com/wowu/docker-rollout/v0.14/docker-rollout -o ~/.docker/cli-plugins/docker-rollout
chmod +x ~/.docker/cli-plugins/docker-rollout
```

```bash
cd deployment
./deploy.sh rest-api 0.0.028-alpine      # fija el tag en overwrite.env, pull, rollout, verifica vía Traefik
                                         # (+ recrea rest-api-worker si REST_API_APP_ROLE=api)
./deploy.sh web 0.0.010-alpine
./deploy.sh frontend 0.0.008-alpine      # app de gestión (profile admin)
./deploy.sh all                          # re-despliega los tags ya fijados (API y luego web)
./deploy.sh --backup exchange-rates rest-api 0.0.028-alpine   # backup-stack run antes del rollout
```

Qué hace: valida el tag (nunca `latest`) → lo fija en `overwrite.env` y regenera `.env` → `docker compose pull` (un tag inexistente aborta antes de tocar nada) → backup opcional → asegura `traefik` → `docker rollout` (duplica réplicas, espera healthy, **drena** las viejas con el hook `docker-rollout.pre-stop-hook` y las elimina) → verifica la respuesta a través de Traefik. Si el servicio no corría, hace el primer `up`.

- **Rollback:** el mismo comando con el tag anterior.
- **Draining:** el hook crea `/tmp/drain` en la réplica vieja, su healthcheck falla, Traefik la saca del pool y espera 20 s a que terminen los requests en curso. Los labels se leen del contenedor viejo: el hook aplica a partir del segundo deploy con este compose.
- **Migraciones:** la réplica nueva aplica las migraciones al arrancar mientras la vieja sigue sirviendo → solo cambios compatibles hacia atrás (expand/contract); los destructivos, en dos releases.
- Timeout de salud configurable con `ROLLOUT_TIMEOUT_S` (default 180).
- La CI ejecuta un rollout real con 2 réplicas y carga continua: falla si un solo request falla.

### Primer despliegue de la app de gestión

Requiere un Release publicado de `exchange-rates-frontend` y la API en **`0.0.020` o superior** (las anteriores no tienen login), con las cuentas activas (`rest_api_jwt_secret` + base de datos).

```bash
./generate_secrets.sh                    # crea el archivo que falte con su placeholder
./generate_random_secrets.sh             # elegir frontend_session_password
./deploy.sh frontend <tag>
```

- La primera vez que se aplica este compose, Traefik se recrea para abrir el puerto nuevo: unos segundos de corte en la API y la web.
- En nginx-proxy-manager, un subdominio propio → `exchange-rates_traefik:3001`, **con TLS**: la cookie de sesión es `Secure`. Conviene restringirlo por IP o VPN (Access List).
- Para entrar hace falta una cuenta con roles de staff; el primer `super_admin` se asigna con el token break-glass de la API.

---

## Backups (`backup-stack`)

Los dumps los hace [`backup-stack`](https://github.com/fenix-core/backup-stack) en el host (pg_dump dentro del contenedor de Postgres, cifrado `age`, subida a S3/R2, verificación, retención, restore-test mensual, métricas). Este repo solo aporta el target:

```bash
sudo cp deployment/backup/exchange-rates.env.example /etc/backup-stack/targets/exchange-rates.env
sudo nano /etc/backup-stack/targets/exchange-rates.env    # PG_CONTAINER, HC_URL, HC_URL_RESTORE
sudo backup-stack run exchange-rates
sudo backup-stack restore-test exchange-rates
sudo backup-stack schedule                                 # timers systemd
```

- `PG_CONTAINER`: `database-stack_postgres-db` en producción; `exchange-rates_postgres-db` con el Postgres embebido.
- Roles `stack_backup` / `stack_restore`: una vez por servidor Postgres con `sql/roles-postgres.sql` de `backup-stack` (el comando exacto está en su cabecera, cambiando el contenedor si es el embebido).
- Frecuencia 3×/día (RPO ≤ 8 h), `KEEP_LAST=90` ≈ 30 días + copia mensual; el restore-test valida conteos de tablas de `app` y que `app.rates` no esté vacía.
- Antes de un deploy con migraciones: `./deploy.sh --backup exchange-rates …`.

### Subir de versión mayor el Postgres embebido (16 → 19)

Solo aplica al perfil `db` / `postgres`; con `database-stack` la versión la maneja ese repo. Postgres no abre los datos de otra versión mayor y desde la 18 la imagen los guarda en `/var/lib/postgresql/<versión>/docker`: con el volumen viejo el contenedor **aborta sin tocarlo**. Hay que pasar los datos con un dump, **antes** de actualizar el repo (corta el servicio mientras dura):

```bash
# 1. Con la versión vieja todavía corriendo: frenar a quien escribe y hacer el dump
docker compose --profile all --profile worker stop rest-api rest-api-worker
docker compose exec -T postgres pg_dump -U postgres -Fc exchange_rates > exchange-rates.dump
docker compose --profile db down

# 2. Copiar el volumen viejo (rollback) y borrarlo
docker volume create exchange-rates_postgres_data_pg16
docker run --rm -v exchange-rates_postgres_data:/from:ro -v exchange-rates_postgres_data_pg16:/to alpine:3.25 cp -a /from/. /to/
docker volume rm exchange-rates_postgres_data

# 3. Actualizar el repo, levantar Postgres vacío (crea los roles) y restaurar ANTES de la API
git pull && ./generate-env.sh
docker compose --profile db up -d --wait
docker compose exec -T postgres pg_restore -U postgres -d exchange_rates --exit-on-error < exchange-rates.dump

# 4. Levantar el resto con los perfiles habituales
```

Redis 7.4 → 8 lee el volumen existente sin pasos extra, pero no se puede volver a 7.4 con esos datos (es cache: se puede vaciar).

---

## Redes externas opcionales

| Variable | Default | Producción |
|---|---|---|
| `EXTERNAL_DB_NETWORK_ENABLED` | `false` | `true` |
| `EXTERNAL_DB_NETWORK` | `<proyecto>_database` | `database-stack_network` |
| `EXTERNAL_PROXY_NETWORK_ENABLED` | `false` | `true` |
| `EXTERNAL_PROXY_NETWORK` | `<proyecto>_proxy` | `secure-reverse-proxy_network` |

Con `*_ENABLED=false` el stack crea una red local con ese nombre: no hace falta crear redes "stub" a mano. Con `true` la red debe existir (levantar antes `database-stack` / `secure-reverse-proxy`); `docker compose down` nunca la elimina.

### Producción con `database-stack` + `secure-reverse-proxy`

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
./generate_random_secrets.sh                       # roles de Postgres, JWT, tokens web…
# secrets/redis_password.txt = password de Redis de database-stack
./scripts/create-external-db-roles.sh              # una vez: BD + 4 roles en database-stack
docker compose up -d                               # profile '' → rest-api + web
```

En nginx-proxy-manager: proxy host de la API → `exchange-rates_traefik:8181`; de la web → `exchange-rates_traefik:3000`; de la app de gestión → `exchange-rates_traefik:3001`. Con NPM + Traefik delante, `REST_API_TRUSTED_PROXY_HOPS=2` (default); si el dominio además pasa por Cloudflare, `3`. Primer despliegue paso a paso: [playbook](.ai/playbooks/vps-first-deployment.md). Para actualizar versiones usar `./deploy.sh` (ver arriba), no `docker compose up`.

`create-external-db-roles.sh` es idempotente: re-ejecutarlo tras rotar secretos solo sincroniza las contraseñas.

---

## Variables

Todas viven en [`deployment/env_template.env`](deployment/env_template.env) (versionado, comentado) y se sobreescriben en `deployment/overwrite.env` (gitignored; ejemplos en [`overwrite_template.env`](deployment/overwrite_template.env)). Las más importantes:

| Variable | Default | Descripción |
|---|---|---|
| `COMPOSE_PROJECT_NAME` | `exchange-rates` | Prefijo de contenedores, redes y volúmenes |
| `TIME_ZONE` | `America/Caracas` | TZ de todos los contenedores |
| `REST_API_IMAGE` | `fenixcoreenterprises/exchange-rates-api` | Imagen de la API; con host si es otro registry (`ghcr.io/…`) |
| `REST_API_IMAGE_TAG` | `0.0.028-alpine` | Tag de la API (obligatorio, nunca `latest`) |
| `TRAEFIK_BIND_ADDRESS` | `127.0.0.1` | Dirección del host donde Traefik publica los puertos de la API, la web y el frontend |
| `REST_API_REPLICAS` | `1` | Réplicas de la API (`docker rollout` duplica temporalmente) |
| `REST_API_EXTERNAL_PORT` | `8181` | Puerto host de la API (vía Traefik) |
| `REST_API_TRUSTED_PROXY_HOPS` | `2` | Proxies delante de la API: 3 = Cloudflare + NPM + Traefik; 2 = NPM + Traefik; 1 = solo Traefik |
| `REST_API_DB_HOST` | `postgres` | `postgres` (embebido) o `database-stack_postgres-db` |
| `REST_API_DB_USER` | `exchange_rates_app` | Vacío = API sin persistencia |
| `REST_API_CACHE_IS_EXTERNAL` | `N` | `Y` para usar Redis (`REST_API_CACHE_HOST`) |
| `WEB_IMAGE` | `fenixcoreenterprises/exchange-rates-web` | Imagen de la web; con host si es otro registry |
| `WEB_IMAGE_TAG` | `0.0.010-alpine` | Tag de la web (`<release>-alpine` de `exchange-rates-web`) |
| `WEB_REPLICAS` | `1` | Réplicas de la web |
| `WEB_EXTERNAL_PORT` | `8180` | Puerto host de la web (vía Traefik) |
| `WEB_API_BASE_URL` | `http://traefik:8181` | API que consume el BFF de Nuxt (red interna, vía Traefik) |
| `WEB_SITE_URL` | `http://localhost:8180` | URL pública (canonical, sitemap) |
| `FRONTEND_IMAGE` | `fenixcoreenterprises/exchange-rates-frontend` | Imagen de la app de gestión |
| `FRONTEND_IMAGE_TAG` | `0.0.008-alpine` | Tag de la app de gestión (`<release>-alpine` de `exchange-rates-frontend`) |
| `FRONTEND_EXTERNAL_PORT` | `8182` | Puerto host de la app de gestión (vía Traefik) |
| `FRONTEND_API_BASE_URL` | `http://rest-api:8181` | API que consume su BFF (red interna, sin Traefik) |
| `WEB_CAPTCHA_PROVIDER` / `WEB_CAPTCHA_SITE_KEY` | vacío | `turnstile` o `recaptcha` |
| `WEB_ADSENSE_CLIENT` / `WEB_AD_SLOT_*` | vacío | AdSense; vacío = sin anuncios |

---

## Secretos

Docker file-secrets en `deployment/secrets/<nombre>.txt`, montados en `/run/secrets/<nombre>`. Nunca en `.env`.

| Secreto | Generado | Uso |
|---|---|---|
| `postgres_password` | ✅ | Admin del cluster embebido |
| `postgres_migration_password` | ✅ | Rol `exchange_rates_migration` (DDL, dueño de la BD) |
| `postgres_app_password` | ✅ | Rol `exchange_rates_app` (CRUD de la API) |
| `postgres_readonly_password` | ✅ | Rol `exchange_rates_readonly` (BI / reportes) |
| `postgres_public_password` | ✅ | Rol `exchange_rates_public` (tablas públicas) |
| `redis_password` | ✅ | Redis embebido (o el de `database-stack`, a mano) |
| `redis_commander_password`, `pgadmin_password` | ✅ | UIs de `db-tools` |
| `rest_api_jwt_secret` | ✅ | Cuentas `/auth`, `/me` (placeholder = desactivado) |
| `rest_api_webhook_signing_key` | ✅ | Firma de webhooks (ADR 0013) |
| `rest_api_admin_api_token` | ✅ | Token break-glass de `/admin/*` |
| `web_internal_token` | ✅ | SSR → BFF sin captcha |
| `web_session_password` | ✅ | Cookie sellada de "humano verificado" |
| `frontend_session_password` | ✅ | Cookie de sesión de la app de gestión (placeholder = login desactivado) |
| `web_captcha_secret_key` | ✋ manual | Secret de Turnstile / reCAPTCHA |
| `rest_api_banxico_token` | ✋ manual | Proveedor MX/Banxico (opcional) |

- Postgres/Redis: la API y las imágenes oficiales leen el archivo vía `*_FILE`.
- El resto se exporta desde el archivo al arrancar el contenedor; un valor que empieza con `changeme` cuenta como vacío, así la función queda **desactivada** en vez de correr con un valor débil.
- **Rotación:** `./generate_random_secrets.sh` → elegir el secreto → `docker compose up -d --force-recreate <servicio>`. Para roles de Postgres en `database-stack`, re-correr `./scripts/create-external-db-roles.sh`. En el Postgres embebido los roles se crean solo en el primer arranque (volumen vacío).

---

## Validación

[`deployment-validate.yml`](.github/workflows/deployment-validate.yml) corre en cada PR: shellcheck, servicios por perfil, `rest-api`/`web`/`frontend` sin `container_name` ni `ports`, redes externas, límites de CPU/RAM × réplicas (≤ 75 % de 12 GiB), smoke test standalone (`back` + `db`: 4 roles + migraciones, vía Traefik), rollout sin downtime con 2 réplicas bajo carga e imágenes fijadas existentes en su registry.

```bash
cd deployment && ./scripts/check-resource-budget.sh -- --profile all --profile db
```

## Licencia

BUSL-1.1 — ver [`LICENSE`](LICENSE). Nunca incorporar código GPL/AGPL.
