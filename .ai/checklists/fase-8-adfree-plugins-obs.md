# Fase 8 — App ad-free + plugins + observability + extras

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

> Mezcla varias features. Priorizar según demanda.

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 24 | 7 | 17 | 29% | 🟡 En progreso |
<!-- resumen-totales:end -->

## Sub-tarea 8.1 — App ad-free (mobile)

- [ ] [P1/C3] IAP Flutter (one-time $1.99 o $0.99/mo)
- [ ] [P1/C2] Backend: flag `ad_free` en cuenta usuario, sincronizado vía IAP receipt
- [ ] [P1/C2] App: detect flag, hide AdMob calls

## Sub-tarea 8.2 — Plugins (repos separados)

- [ ] [P2/C2] Migration: plugin_keys
- [ ] [P2/C3] Endpoint `POST /plugins/{shopify|prestashop}/activate` valida `purchase_token`
- [ ] [P2/C5] Repo `exchange-rates-prestashop` — módulo PHP (stack desconocido para owner)
- [ ] [P2/C5] Repo `exchange-rates-shopify` — app Node/Remix (stack desconocido para owner)

## Sub-tarea 8.3 — Webhooks (outgoing a clientes)

**Spec:** [11-webhooks](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/11-webhooks.md).

> Adelantada por ADR 0013 (etapa 2, 2026-10-03; self-service #76, 2026-12-20). El código vive en `src/notifications/` en vez de `src/webhooks/`.

- [x] [P2/C2] Migration: `webhook_subscriptions` + `webhook_deliveries` (+ dueño `users_id`) — 2026-10-03 (dueño: 2026-12-20)
- [ ] [P2/C2] Migration: `alert_rules`
- [x] [P2/C3] Firma HMAC-SHA256 (`src/notifications/webhook.rs`, secreto derivado de `WEBHOOK_SIGNING_KEY`) — 2026-10-03
- [x] [P2/C3] Worker delivery con backoff + dead-letter (`src/notifications/dispatcher.rs`) — 2026-10-03
- [x] [P2/C2] Endpoints `/me/webhooks` (crear, listar, ver, desactivar, entregas) + `/me/webhooks/{id}/test`, con protección SSRF — 2026-12-20
- [x] [P2/C3] Eventos `rate.published`, `rate.effective` (reemplazan a `rate.updated`) y `provider.fetch_failed` — 2026-10-03
- [ ] [P2/C3] Evento `rate.threshold_crossed`
- [ ] [P2/C3] Alert rules con condiciones JSONB (`abs_change_pct`, `cross_above`, etc.)

## Sub-tarea 8.4 — Observability + hardening

**Spec:** [12-observability](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/12-observability.md).

- [ ] [P1/C3] Setup OpenTelemetry + tracing-opentelemetry
- [ ] [P1/C3] Self-hosted Grafana + Prometheus + Loki + Tempo (docker-compose extra)
- [x] [P1/C3] Métricas HTTP Prometheus — 2026-12-22 (#80): `src/metrics.rs` con `metrics` + `metrics-exporter-prometheus` (en vez de `axum-prometheus`); `/metrics` en un puerto interno aparte, activo solo con `METRICS_PORT`.
- [x] [P1/C3] Métricas custom — 2026-12-27: fetch y llamadas por proveedor, circuit breaker (#89), cache (`rates_cache_lookups_total`), eventos, webhooks, conexiones SSE y cuotas agotadas (`quota_exceeded_total`).
- [ ] [P1/C2] Health endpoints — parcial 2026-12-22 (#80): `/health/live` y `/health/ready` hechos (`src/health.rs`). **Falta `/health/startup`** (o descartarlo: el compose usa `live` y no lo necesita).
- [ ] [P2/C2] Upptime status page (repo separado, GitHub Actions)
- [ ] [P2/C3] Swagger UI via utoipa + utoipa-axum (`/docs`, `/openapi.json`)
- [ ] [P3/C4] API `/v2` con breaking changes (rates como decimal string)
- [ ] [P3/C3] k6 load tests (objetivo: p95 < 50ms a 5k rps en endpoint cacheado)
