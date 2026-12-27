# `.ai/` — Hub del ecosistema de tasas de cambio

Plan y reglas comunes de todos los repos. Lo que describe el código de un solo repo vive en el `.ai/` de ese repo ([ADR 0016](decisions/0016-hub-and-documentation-ownership.md)).

## Qué leer aquí

| Necesito | Archivo |
|---|---|
| Qué se construye, cuándo y por qué | [`ROADMAP.md`](ROADMAP.md) |
| Qué falta, por fase | [`checklist.md`](checklist.md) |
| Qué falta, por dominio | [`checklist-vertical.md`](checklist-vertical.md) |
| Qué está publicado y desplegado hoy | [`context/current-state.md`](context/current-state.md) |
| Modelo de negocio y proyecciones | [`context/monetization.md`](context/monetization.md), [`context/financial-projections.md`](context/financial-projections.md) |
| Términos del dominio | [`context/glossary.md`](context/glossary.md) |
| Decisiones comunes e índice de ADR | [`decisions/README.md`](decisions/README.md) |
| Diseño de la infraestructura | [`specs/14-infrastructure.md`](specs/14-infrastructure.md) |
| Desplegar, respaldar, configurar | [`../README.md`](../README.md) |
| Hacer el primer despliegue en el VPS | [`playbooks/vps-first-deployment.md`](playbooks/vps-first-deployment.md) |
| Responder a una falla en producción | [`playbooks/incident-response.md`](playbooks/incident-response.md) |

`prompts/v1-master-brief.md` es el pedido original del producto; se conserva como referencia histórica.

## Dónde está lo de cada repo

| Repo | Rol | Fases del plan | Documentación |
|---|---|---|---|
| `exchange-rates-api` | API REST en Rust | 1, 4 a 8 | [`.ai/`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai) |
| `exchange-rates-web` | Portal público | 2 | [`.ai/`](https://github.com/fenix-core/exchange-rates-web/tree/main/.ai) |
| `exchange-rates-frontend` | App de gestión | Interfaz de `/admin/*` (Fase 4) | [`.ai/`](https://github.com/fenix-core/exchange-rates-frontend/tree/main/.ai) |
| `exchange-rates-app` | App móvil | 3 y 8.1 | [`.ai/`](https://github.com/fenix-core/exchange-rates-app/tree/main/.ai), en definición |
| `exchange-rates-stack` | Despliegue y hub | Transversal | Este directorio |

## Al cerrar una tarea

1. Marcarla en su archivo de `checklists/` con fecha y número de PR (`repo#N`).
2. Recalcular los totales: `python3 .ai/tools/totals.py`. Al terminar, `python3 .ai/tools/audit.py`.
3. Actualizar el `current-state.md` del repo que cambió; el de aquí, solo si cambió un release o un despliegue.
