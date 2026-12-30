---
paths:
  - "deployment/**"
  - ".github/workflows/deployment-validate.yml"
---
# Al tocar `deployment/`

- Patrón heredado de `centro-optico-vicente/deployment`: `env_template.env` (versionado) + `overwrite.env` (local) → `./generate-env.sh` → `.env`; secretos como Docker file-secrets en `deployment/secrets/` (nunca en `.env`).
- **Perfiles mínimos:** `''` = back + front; `back`/`backend`/`api`, `front`/`frontend`/`web`, `admin` (app de gestión, servicio `frontend`), `worker` (trabajos de fondo de la API, servicio `rest-api-worker`, con `REST_API_APP_ROLE=api`), `db` (+ `postgres`, `cache`, `db-tools`). Al agregar un servicio, actualizar la verificación de perfiles del workflow y los dos README.
- **Redes externas opcionales** con `EXTERNAL_*_NETWORK_ENABLED` + nombre; nunca asumir que `database-stack` / `secure-reverse-proxy` existen.
- Todo servicio lleva `deploy.resources.limits` (cpu + memoria) y `memswap_limit` igual a la memoria (`scripts/check-resource-budget.sh` lo exige).
- Imágenes configurables (`REST_API_IMAGE`, `WEB_IMAGE`; default Docker Hub `fenixcoreenterprises/*`), tags fijos, nunca `latest`.
- **Proxy interno (ADR 0010):** `traefik` publica los únicos puertos (en `TRAEFIK_BIND_ADDRESS`); `rest-api`/`web`/`frontend` sin `container_name` ni `ports` (los exige `docker rollout`, lo valida la CI). Rutas por labels `traefik.*`; NPM apunta a `<proyecto>_traefik:8181|3000|3001`.
- **Deploy:** `deployment/deploy.sh <servicio> <tag>` (docker-rollout, drenado por label `docker-rollout.pre-stop-hook`); nunca `docker compose up` para actualizar versiones en producción.
- **Backups:** los hace `backup-stack` en el host; acá solo vive el target `deployment/backup/exchange-rates.env.example`.
- **Variable nueva:** agregarla a `env_template.env` con comentario, a `overwrite_template.env` si producción la cambia, y a la tabla de los dos README (`README.md` y `README.es.md`). Secreto nuevo: su plantilla en `secrets_template/`.
- **VPS compartido** con otros proyectos: no cambiar puertos, redes ni límites que puedan afectarlos sin acordarlo.
- **nginx-proxy-manager** no arranca si el destino de cualquiera de sus proxy hosts no resuelve, y deja sin servicio a todos los dominios del VPS. No renombrar ni eliminar `<proyecto>_traefik` mientras un proxy host le apunte.
