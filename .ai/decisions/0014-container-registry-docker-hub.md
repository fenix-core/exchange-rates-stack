# ADR 0014 — Docker Hub como registry de imágenes; GHCR solo opt-in

- **Status:** Aceptado
- **Fecha:** 2026-10-12
- **Supersede parcialmente:** [ADR 0008](0008-infrastructure.md) (sección "Container registry: GHCR primary + Docker Hub mirror" y reglas operativas que la referencian)

## Contexto

[ADR 0008](0008-infrastructure.md) definió **GHCR como registry primario** y Docker Hub como espejo público. En la práctica:

- Los repos del ecosistema (`fenix-core/exchange-rates-api`, `fenix-core/exchange-rates-web`, …) son **privados**. En repos privados las imágenes de GHCR consumen el almacenamiento de **GitHub Packages**, cuya cuota gratuita es chica y se pasa rápido a cobro — incompatible con [ADR 0007](0007-only-free-tools.md) (cero costo recurrente fuera de VPS + dominio).
- El `publish.yaml` real de la API **ya publicaba solo a Docker Hub** (cuenta `fenixcoreenterprises`); el ADR había quedado desalineado con lo que se opera.
- El argumento de GHCR (pulls sin rate limit) no pesa a esta escala: 1 VPS que hace pull autenticado solo en cada deploy queda muy por debajo del límite de Docker Hub (200 pulls / 6 h autenticado).

## Decisión

1. **Docker Hub es el registry por defecto** de todas las imágenes del ecosistema. CI publica en cada GitHub Release (`release: published`), solo desde código que pasó CI.
2. **El registry es configurable por repo, uno solo** (mismo contrato en todos los repos: `exchange-rates-api`, `exchange-rates-web`, `optibienestar-360-*`): `DOCKER_HUB_REGISTRY` + `DOCKER_HUB_REPOSITORY` con host. GHCR queda como opción explícita (`DOCKER_HUB_REGISTRY=ghcr.io`, `DOCKER_HUB_REPOSITORY=ghcr.io/<org>/<repo>`), nunca por defecto ni como lógica especial en el workflow. Usarlo solo si el repo pasa a público (GHCR es gratis para imágenes públicas) o si aparece un motivo concreto.
3. **Configuración estándar por repo** (variables + secreto de GitHub Actions):

   | Nombre | Tipo | Valor |
   |---|---|---|
   | `DOCKER_HUB_USERNAME` | variable | `fenixcoreenterprises` |
   | `DOCKER_HUB_REPOSITORY` | variable | `fenixcoreenterprises/<repo>` |
   | `DOCKER_HUB_REGISTRY` | variable | `https://index.docker.io/v1/` (solo endpoint de login; **nunca** prefijar nombres de imagen con él) |
   | `DOCKER_HUB_TOKEN` | secreto | Access token de Docker Hub (no la contraseña) |

4. **Tags:** `vX.Y.Z` siempre; `latest` solo en releases que no son prerelease. El compose de producción referencia un tag fijo.
5. **Producción hace pull desde Docker Hub** con `docker login` autenticado en el VPS.

## Alternativas descartadas

- **GHCR primary (ADR 0008 original):** costo de storage en repos privados.
- **Registry self-hosted en el VPS** (`registry:2`): gratis, pero agrega un servicio más que operar y respaldar en el mismo single point of failure.

## Consecuencias

- `docker-compose.yaml` de producción:
  ```yaml
  api:
    image: ${REGISTRY:-docker.io/fenixcoreenterprises}/exchange-rates-api:${API_VERSION}
  ```
- Si Docker Hub falla o limita, el fallback es apuntar las variables `DOCKER_HUB_*` del repo a otro registry, publicar un release y cambiar la imagen en el stack de despliegue (`REST_API_IMAGE` / `WEB_IMAGE` en `exchange-rates-stack`).
- El workflow de publicación debe **fallar** si no hay ningún registry configurado, en vez de terminar en verde sin imagen.
- Referencias: `publish.yaml` de `exchange-rates-api` y de `exchange-rates-web` (mismo contrato `DOCKER_HUB_*`, tags `<release>-alpine` + `alpine`).
