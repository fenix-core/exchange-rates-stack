# Estado del ecosistema

> Qué está publicado y desplegado. El estado del código de cada repo está en su propio `.ai/context/current-state.md`.

Última actualización: **2026-12-27**.

## Releases

| Repo | Release | Desplegado |
|---|---|---|
| `exchange-rates-api` | `0.0.025` | Sí, pero una versión anterior (ver abajo) |
| `exchange-rates-web` | `0.0.006` | No |
| `exchange-rates-frontend` | `0.0.004` | Sin confirmar |
| `exchange-rates-stack` | `0.0.1` (fija las tres versiones de arriba) | Sin confirmar en el VPS |
| `exchange-rates-app` | — | En definición; en pausa hasta validar la web |

La API tiene en `main`, sin release todavía, la métrica `quota_exceeded_total` (api#97).

## Producción

Contabo Cloud VPS 20 + Cloudflare; `https://rates-api.jeaninformatico.com/` detrás de nginx-proxy-manager ([ADR 0010](../decisions/0010-proxy-two-tier.md)).

La API desplegada es la `0.0.013`, anterior a la persistencia y al widget. Verificado el 2026-12-27: `/v1/ve/bcv/usd/history` responde **502** y `/v1/public/widget/ve/bcv` responde **404**. Eso bloquea el gráfico histórico y el snippet del widget de la [Fase 2](../checklists/fase-2-web-frontend-ads.md).

Pendiente en el VPS, según el último registro (2026-10-18). Los pasos están en el [playbook del primer despliegue](../playbooks/vps-first-deployment.md):

1. Habilitar Postgres con el código actual.
2. Instalar `docker-rollout` y apuntar nginx-proxy-manager a `exchange-rates_traefik:8181|3000`.
3. Instalar el target de `backup-stack` y su prueba de restauración.

## Riesgo conocido en el borde

nginx-proxy-manager es compartido por todo el VPS y no arranca si el destino de uno de sus proxy hosts no resuelve: caen todos los dominios, también los de este stack. OptiBienestar propone reemplazarlo por un Traefik en el borde (su ADR 0043, en estado Propuesto). Si se acepta, habrá que revisar aquí el [ADR 0010](../decisions/0010-proxy-two-tier.md).

## Próximo paso

1. Desplegar la versión actual de la API y la web, y después solicitar AdSense. Urge: el histórico del USDT no se puede importar hacia atrás, así que cada día sin base de datos se pierde.
2. Mejorar el portal con lo definido para la app ([Fase 2](../checklists/fase-2-web-frontend-ads.md)). No espera al despliegue.
