# Estado del ecosistema

> Qué está publicado y desplegado. El estado del código de cada repo está en su propio `.ai/context/current-state.md`.

Última actualización: **2026-12-29**.

## Releases

| Repo | Release | Desplegado |
|---|---|---|
| `exchange-rates-api` | `0.0.028` | Sí, 2026-12-29 |
| `exchange-rates-web` | `0.0.010` | Sí, 2026-12-29 |
| `exchange-rates-frontend` | `0.0.008` | Sí, 2026-12-29 |
| `exchange-rates-stack` | `0.0.1` (`main` fija las tres versiones de arriba) | Sí, `main` |
| `exchange-rates-app` | — | En definición; en pausa hasta validar la web |

## Producción

Contabo Cloud VPS 20 + Cloudflare, detrás de nginx-proxy-manager ([ADR 0010](../decisions/0010-proxy-two-tier.md)). Desplegado el 2026-12-28 con el [playbook](../playbooks/vps-first-deployment.md), en `/opt/Development/exchange-rates-stack`, proyecto de Compose `exchange-rates-stack`.

| Dominio (`.jeaninformatico.com`) | Servicio | Destino en NPM |
|---|---|---|
| `rates-api` | API | `exchange-rates-stack_traefik:8181` |
| `tasas` (canónico) y `rates` | Portal | `exchange-rates-stack_traefik:3000` |
| `rates-admin` | App de gestión | `exchange-rates-stack_traefik:3001` |

- **Datos:** Postgres y Redis de `database-stack`. Histórico del BCV importado desde el 2026-10-02; el de Binance empieza el día del despliegue.
- **Sin límite de consultas anónimas** (`REST_API_RATE_LIMIT_ANON_PER_MIN=0`), hasta definir la monetización: hay usuarios externos de la API.
- **Volver a la API `0.0.027`:** no basta con cambiar el tag. La `0.0.028` borró los permisos `users:write` y `roles:write`, que la anterior exige para administrar usuarios y roles: habría que volver a crearlos.
- **API anterior:** era la `0.0.018`, aunque respondía `0.0.013` por una variable vieja. Sigue encendida como `exchange-rates-old_rest-api`, solo para volver atrás.
- **Backups:** `backup-stack`, tres copias al día cifradas y fuera del servidor, y prueba de restauración mensual. La primera copia y su restauración, el 2026-12-28, salieron bien.

Pendiente en el VPS:

1. Restringir `rates-admin` con una Access List.
2. Clave de lectura del repo (deploy key) para poder hacer `git pull` en el servidor: su copia sigue en el PR #15. Las versiones de la API, la web y la app de gestión están fijadas en su `overwrite.env`.
3. Retirar la API anterior, unos días después.

## Riesgo conocido en el borde

nginx-proxy-manager es compartido por todo el VPS y no arranca si el destino de uno de sus proxy hosts no resuelve: caen todos los dominios, también los de este stack. OptiBienestar propone reemplazarlo por un Traefik en el borde (su ADR 0043, en estado Propuesto). Si se acepta, habrá que revisar aquí el [ADR 0010](../decisions/0010-proxy-two-tier.md).

## Próximo paso

1. Los pendientes del VPS.
2. Solicitar AdSense con el portal publicado.
3. Probar el historial y la consulta por fecha en un teléfono real y seguir con lo que falta del portal ([Fase 2](../checklists/fase-2-web-frontend-ads.md)).
