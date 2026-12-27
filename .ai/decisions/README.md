# Índice de ADR

Los ADR aceptados no se re-discuten: para cambiar uno, se escribe otro que lo reemplace. Reglas de ubicación y numeración: [ADR 0016](0016-hub-and-documentation-ownership.md).

**Próximo número libre (hub y API): 0019.**

## Comunes a todo el ecosistema (este repo)

| ADR | Decisión |
|---|---|
| [0007](0007-only-free-tools.md) | Solo OSS, capa gratuita permanente o procesadores que cobran por transacción |
| [0008](0008-infrastructure.md) | VPS Contabo + Cloudflare + Docker Compose (proxy: ver 0010; registry: ver 0014) |
| [0009](0009-code-conventions.md) | Código en inglés, docs en español, nombres descriptivos |
| [0010](0010-proxy-two-tier.md) | nginx-proxy-manager al borde + Traefik interno por stack |
| [0011](0011-pr-and-branch-conventions.md) | Ramas tipadas, Conventional Commits, nunca directo a `main` (texto del PR: ver 0018) |
| [0012](0012-license-busl.md) | Licencia BUSL-1.1; prohibido incorporar GPL/AGPL |
| [0014](0014-container-registry-docker-hub.md) | Imágenes en Docker Hub |
| [0016](0016-hub-and-documentation-ownership.md) | El plan vive en el hub; cada repo es dueño de su documentación |
| [0017](0017-ai-context-budget.md) | Presupuesto de contexto para la IA: brief corto, reglas por ruta y skills |
| [0018](0018-single-pr-proposal.md) | Un solo título y una sola rama por PR; el cuerpo empieza en `## Summary` |

## Propios de cada repo

| Repo | ADR |
|---|---|
| [`exchange-rates-api`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai/decisions) | 0001 a 0006, 0013 (calendario y notificaciones) y 0015 (configuración tipada) |
| [`exchange-rates-web`](https://github.com/fenix-core/exchange-rates-web/tree/main/.ai/decisions) | Secuencia propia |
| [`exchange-rates-frontend`](https://github.com/fenix-core/exchange-rates-frontend/tree/main/.ai/decisions) | Secuencia propia |
