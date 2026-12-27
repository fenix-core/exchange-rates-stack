# Vertical 6 — Webhooks + Alertas

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 12 | 8 | 4 | 67% | 🟡 En progreso |
<!-- resumen-totales:end -->

> Cuenta: Fase 1, tarea 1.6, y sub-tarea 8.3.

## Alcance

Webhooks **salientes** desde la API hacia clientes (no confundir con webhooks de billing entrantes — esos viven en Vertical 4), suscripciones a eventos del sistema (`rate.updated`, `rate.threshold_crossed`, `provider.fetch_failed`), firma HMAC-SHA256, worker de entrega con backoff exponencial + dead-letter, alert_rules con condiciones JSONB (cross_above, abs_change_pct, etc.).

Permite a clientes Pro reaccionar a movimientos del mercado sin hacer polling — value-add clave para usuarios paid.

## Dependencias

- **Vertical 1 (Persistencia + Providers):** se dispara cuando el scheduler persiste un nuevo rate.
- **Vertical 2 (Cache + Scheduler):** el scheduler decide cuándo emitir eventos (después de fetch exitoso).
- **Vertical 3 (Auth + Quotas):** webhooks son configurados desde `/me/webhooks` (autenticado).
- **Vertical 8 (Observabilidad):** delivery worker emite métricas (success rate, p99 latency, dead-letter count).

## Hitos (links a tareas canónicas)

- **[Sub-tarea 8.3 — Webhooks](fase-8-adfree-plugins-obs.md#sub-tarea-83--webhooks-outgoing-a-clientes)** (Fase 8, adelantada por ADR 0013) — hecho: outbox, firma HMAC, worker con dead-letter, `/admin/webhooks` y `/me/webhooks` con protección SSRF, eventos `rate.published` / `rate.effective` / `provider.fetch_failed`. Pendiente: `alert_rules` y `rate.threshold_crossed`.
- **Stream SSE `GET /v1/events`** (ADR 0013 etapa 3, #77) — mismos eventos en vivo, con replay por `Last-Event-ID`. Ver [spec 11](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/11-webhooks.md#stream-sse-get-v1events).

## Specs relevantes

- [`11-webhooks`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/11-webhooks.md) — protocolo, firma, retry policy, dead-letter.
