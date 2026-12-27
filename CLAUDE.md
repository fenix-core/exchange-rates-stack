# exchange-rates-stack

Repo de despliegue (Docker Compose) de `exchange-rates-api` (back) + `exchange-rates-web` (portal público) + `exchange-rates-frontend` (app de gestión), y **hub del ecosistema**. El despliegue vive en [`deployment/`](deployment/) (guía: [`README.md`](README.md)); el plan, los checklists y los ADR comunes, en [`.ai/`](.ai/README.md). Lo que describe el código de un solo repo va en el `.ai/` de ese repo (ADR 0016).

## Convenciones

- Patrón heredado de `centro-optico-vicente/deployment`: `env_template.env` (versionado) + `overwrite.env` (local) → `./generate-env.sh` → `.env`; secretos como Docker file-secrets en `deployment/secrets/` (nunca en `.env`).
- **Perfiles mínimos:** `''` = back + front; `back`/`backend`/`api`, `front`/`frontend`/`web`, `admin` (app de gestión, servicio `frontend`), `worker` (trabajos de fondo de la API, servicio `rest-api-worker`, con `REST_API_APP_ROLE=api`), `db` (+ `postgres`, `cache`, `db-tools`). Al agregar un servicio, actualizar la verificación de perfiles del workflow y el README.
- **Redes externas opcionales** con `EXTERNAL_*_NETWORK_ENABLED` + nombre; nunca asumir que `database-stack` / `secure-reverse-proxy` existen.
- Todo servicio lleva `deploy.resources.limits` (cpu + memoria) y `memswap_limit` igual a la memoria (`scripts/check-resource-budget.sh` lo exige).
- Imágenes configurables (`REST_API_IMAGE`, `WEB_IMAGE`; default Docker Hub `fenixcoreenterprises/*`), tags fijos, nunca `latest`.
- **Proxy interno (ADR 0010):** `traefik` publica los únicos puertos (en `TRAEFIK_BIND_ADDRESS`); `rest-api`/`web`/`frontend` sin `container_name` ni `ports` (los exige `docker rollout`, lo valida la CI). Rutas por labels `traefik.*`; NPM apunta a `<proyecto>_traefik:8181|3000|3001`.
- **Deploy:** `deployment/deploy.sh <servicio> <tag>` (docker-rollout, drenado por label `docker-rollout.pre-stop-hook`); nunca `docker compose up` para actualizar versiones en producción.
- **Backups:** los hace `backup-stack` en el host; acá solo vive el target `deployment/backup/exchange-rates.env.example`.
- Código/comentarios de compose y scripts en inglés; docs en español.
- **Nunca commits directos a `main`** (hook `.githooks/pre-push`: `git config core.hooksPath .githooks`). Sin `Co-Authored-By`.
- Licencia BUSL-1.1: nunca incorporar GPL/AGPL.

## Verificación

```bash
cd deployment && ./generate-env.sh && python3 generate_secrets.py secrets_template secrets
docker compose --profile all --profile admin --profile db --profile db-tools config --quiet
./scripts/check-resource-budget.sh -- --profile all --profile admin --profile db --profile db-tools
```
