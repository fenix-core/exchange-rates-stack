# exchange-rates-stack

Repo de despliegue (Docker Compose) del ecosistema de tasas de cambio:

| Servicio | Imagen | Repo |
|---|---|---|
| `rest-api` (back) | `fenixcoreenterprises/exchange-rates-api` (configurable: `REST_API_IMAGE`) | [`exchange-rate-api`](https://github.com/fenix-core/exchange-rate-api) |
| `web` (front) | `fenixcoreenterprises/exchange-rates-web` (configurable: `WEB_IMAGE`) | [`exchange-rates-web`](https://github.com/fenix-core/exchange-rates-web) |
| `postgres`, `redis` (db, opcionales) | `postgres:16.4-alpine3.20`, `redis:7.4.5-alpine3.21` | — |
| `pgadmin`, `redis-commander` (opcionales) | `dpage/pgadmin4`, `redis-commander` | — |

Se integra opcionalmente con [`database-stack`](https://github.com/fenix-core/database-stack) (Postgres/Redis compartidos) y [`secure-reverse-proxy`](https://github.com/fenix-core/secure-reverse-proxy) (nginx-proxy-manager con TLS), uniéndose a sus redes. Sin ellos corre standalone.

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
| _(default, sin flag)_ | `rest-api`, `web` | Despliegue normal: apps contra Postgres/Redis externos (o sin persistencia) |
| `all` | `rest-api`, `web` | Alias explícito del default; se compone con `db` / `db-tools` |
| `back` · `backend` · `api` | `rest-api` | Solo el backend |
| `front` · `frontend` · `web` | `web` | Solo el frontend (apuntando a una API en otro lado con `WEB_API_BASE_URL`) |
| `db` | `postgres`, `redis` | Base de datos y cache embebidas (local / standalone) |
| `postgres` | `postgres` | Solo Postgres embebido |
| `cache` | `redis` | Solo Redis embebido |
| `db-tools` | `pgadmin`, `redis-commander` | UIs de administración (combinar con `db`) |

Pasar un `--profile` desactiva el default: para API + BD embebida usar `--profile back --profile db`, o `--profile all --profile db` para todo.

`rest-api` espera a que `postgres` y `redis` estén sanos **solo si** están activos (`depends_on … required: false`); así no arranca sin persistencia por una carrera de inicio.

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

En nginx-proxy-manager: proxy host de la API → `exchange-rates_rest-api:8181`; de la web → `exchange-rates_web:3000`. Con NPM delante, `REST_API_TRUSTED_PROXY_HOPS=1` (default).

`create-external-db-roles.sh` es idempotente: re-ejecutarlo tras rotar secretos solo sincroniza las contraseñas.

---

## Variables

Todas viven en [`deployment/env_template.env`](deployment/env_template.env) (versionado, comentado) y se sobreescriben en `deployment/overwrite.env` (gitignored; ejemplos en [`overwrite_template.env`](deployment/overwrite_template.env)). Las más importantes:

| Variable | Default | Descripción |
|---|---|---|
| `COMPOSE_PROJECT_NAME` | `exchange-rates` | Prefijo de contenedores, redes y volúmenes |
| `TIME_ZONE` | `America/Caracas` | TZ de todos los contenedores |
| `REST_API_IMAGE` | `fenixcoreenterprises/exchange-rates-api` | Imagen de la API; con host si es otro registry (`ghcr.io/…`) |
| `REST_API_IMAGE_TAG` | `0.0.019-alpine` | Tag de la API (obligatorio, nunca `latest`) |
| `REST_API_EXTERNAL_PORT` | `8181` | Puerto host de la API |
| `REST_API_DB_HOST` | `postgres` | `postgres` (embebido) o `database-stack_postgres-db` |
| `REST_API_DB_USER` | `exchange_rates_app` | Vacío = API sin persistencia |
| `REST_API_CACHE_IS_EXTERNAL` | `N` | `Y` para usar Redis (`REST_API_CACHE_HOST`) |
| `WEB_IMAGE` | `fenixcoreenterprises/exchange-rates-web` | Imagen de la web; con host si es otro registry |
| `WEB_IMAGE_TAG` | `0.0.001-alpine` | Tag de la web (`<release>-alpine` de `exchange-rates-web`) |
| `WEB_EXTERNAL_PORT` | `8180` | Puerto host de la web |
| `WEB_API_BASE_URL` | `http://rest-api:8181` | API que consume el BFF de Nuxt (red interna) |
| `WEB_SITE_URL` | `http://localhost:8180` | URL pública (canonical, sitemap) |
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
| `web_captcha_secret_key` | ✋ manual | Secret de Turnstile / reCAPTCHA |
| `rest_api_banxico_token` | ✋ manual | Proveedor MX/Banxico (opcional) |

- Postgres/Redis: la API y las imágenes oficiales leen el archivo vía `*_FILE`.
- El resto se exporta desde el archivo al arrancar el contenedor; un valor que empieza con `changeme` cuenta como vacío, así la función queda **desactivada** en vez de correr con un valor débil.
- **Rotación:** `./generate_random_secrets.sh` → elegir el secreto → `docker compose up -d --force-recreate <servicio>`. Para roles de Postgres en `database-stack`, re-correr `./scripts/create-external-db-roles.sh`. En el Postgres embebido los roles se crean solo en el primer arranque (volumen vacío).

---

## Validación

[`deployment-validate.yml`](.github/workflows/deployment-validate.yml) corre en cada PR: shellcheck, servicios por perfil, redes externas, límites de CPU/RAM (≤ 75 % de 12 GiB), smoke test standalone (`back` + `db`: 4 roles + migraciones) e imágenes fijadas existentes en su registry.

```bash
cd deployment && ./scripts/check-resource-budget.sh -- --profile all --profile db
```

## Licencia

BUSL-1.1 — ver [`LICENSE`](LICENSE). Nunca incorporar código GPL/AGPL.
