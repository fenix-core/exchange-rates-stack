# exchange-rates-stack

Dos cosas en un repo: el **despliegue** (Docker Compose) de la API, el portal y la app de gestión, en [`deployment/`](deployment/); y el **hub** del ecosistema (plan, checklists y ADR comunes), en [`.ai/`](.ai/README.md).

| Repo hermano | Rol |
|---|---|
| `../exchange-rates-api` | API REST en Rust |
| `../exchange-rates-web` | Portal público (Nuxt SSR + BFF) |
| `../exchange-rates-frontend` | App de gestión (Nuxt SPA + BFF) |
| `../exchange-rates-app` | App móvil, en definición |

Lo que describe el código de un solo repo va en el `.ai/` de ese repo, no aquí ([ADR 0016](.ai/decisions/0016-hub-and-documentation-ownership.md)).

## Reglas duras

1. **Git:** nunca commit directo a `main`; rama `<tipo>/<kebab>` con `--no-track` y PR. Sin `Co-Authored-By`. Activar el hook una vez: `git config core.hooksPath .githooks`.
2. **Idioma:** código, comentarios, commits y PR en inglés; docs en español. El README va en los dos idiomas (`README.md` en inglés, `README.es.md` en español): todo cambio se hace en ambos.
3. **Licencia BUSL-1.1:** nunca incorporar código GPL/AGPL. Solo herramientas OSS o con capa gratuita permanente.
4. **Secretos** como archivos en `deployment/secrets/`, nunca en `.env` ni en git. No abrirlos ni mostrarlos.
5. **Imágenes** con tag fijo, nunca `latest`. En producción se actualiza con `deployment/deploy.sh`, nunca con `docker compose up`.
6. **El VPS es compartido:** confirmar con el usuario antes de cualquier acción en el servidor.
7. **No re-discutir** un ADR aceptado: se cambia con otro ADR.

## Qué leer según la tarea

| Tarea | Leer / usar |
|---|---|
| ¿Ya está decidido? | [`.ai/decisions/README.md`](.ai/decisions/README.md) |
| Elegir o marcar trabajo | [`.ai/checklist.md`](.ai/checklist.md) (por fase) o [`.ai/checklist-vertical.md`](.ai/checklist-vertical.md) (por dominio) |
| Qué está publicado y desplegado | [`.ai/context/current-state.md`](.ai/context/current-state.md) |
| Tocar `deployment/` | [`.claude/rules/deployment.md`](.claude/rules/deployment.md) y la sección del [`README.md`](README.md) |
| Primer despliegue en el VPS | [`.ai/playbooks/vps-first-deployment.md`](.ai/playbooks/vps-first-deployment.md) |
| Desplegar o volver atrás | [`README.md`](README.md), sección de despliegue |
| Falla en producción | [`.ai/playbooks/incident-response.md`](.ai/playbooks/incident-response.md) |
| Cambio que toca varios repos | [`.claude/skills/feature-flow/SKILL.md`](.claude/skills/feature-flow/SKILL.md) |
| Reflejar PR mergeados en los docs | [`.claude/skills/docs-sync/SKILL.md`](.claude/skills/docs-sync/SKILL.md) |
| Texto de un PR | [ADR 0011](.ai/decisions/0011-pr-and-branch-conventions.md), enmendado por el [0018](.ai/decisions/0018-single-pr-proposal.md) |

## Verificación

```bash
# deployment/
cd deployment && ./generate-env.sh && python3 generate_secrets.py secrets_template secrets
docker compose --profile all --profile admin --profile db --profile db-tools config --quiet
./scripts/check-resource-budget.sh -- --profile all --profile admin --profile db --profile db-tools

# docs (desde la raíz del repo)
python3 .ai/tools/totals.py --check   # avance de los checklists
python3 .ai/tools/audit.py            # tamaño de los briefs y enlaces, en todos los repos
```
