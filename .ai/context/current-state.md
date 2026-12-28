# Estado del ecosistema

> Qué está publicado y desplegado. El estado del código de cada repo está en su propio `.ai/context/current-state.md`.

Última actualización: **2026-12-28**.

## Releases

| Repo | Release | Desplegado |
|---|---|---|
| `exchange-rates-api` | `0.0.026` | Sí, 2026-12-28 |
| `exchange-rates-web` | `0.0.008` | Sí, 2026-12-28 |
| `exchange-rates-frontend` | `0.0.005` | Sí, 2026-12-28 |
| `exchange-rates-stack` | `0.0.1` (`main` ya fija las tres versiones de arriba) | Sí, `main` |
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
- **API anterior:** era la `0.0.018`, aunque respondía `0.0.013` por una variable vieja. Sigue encendida como `exchange-rates-old_rest-api`, solo para volver atrás.

Pendiente en el VPS:

1. **Backups:** instalar el target de `backup-stack` y probar una restauración. Urge: el histórico de Binance no se puede volver a obtener.
2. Crear el primer `super_admin` y restringir `rates-admin` con una Access List.
3. Clave de lectura del repo (deploy key) para poder hacer `git pull` en el servidor.
4. Retirar la API anterior, unos días después.

## Riesgo conocido en el borde

nginx-proxy-manager es compartido por todo el VPS y no arranca si el destino de uno de sus proxy hosts no resuelve: caen todos los dominios, también los de este stack. OptiBienestar propone reemplazarlo por un Traefik en el borde (su ADR 0043, en estado Propuesto). Si se acepta, habrá que revisar aquí el [ADR 0010](../decisions/0010-proxy-two-tier.md).

## Próximo paso

1. Los pendientes del VPS, empezando por los backups.
2. Solicitar AdSense con el portal publicado.
3. Seguir el portal: gráfico histórico y consulta por fecha, ya desbloqueados ([Fase 2](../checklists/fase-2-web-frontend-ads.md)).
