# Vertical 8 — Observabilidad + Ops

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 35 | 12 | 23 | 34% | 🟡 En progreso |
<!-- resumen-totales:end -->

> Cuenta: Sub-tarea 8.4 y transversal (sin la wishlist del scheduler).

## Alcance

Instrumentación (OpenTelemetry + tracing-opentelemetry), métricas Prometheus (`metrics-exporter-prometheus`), stack de observabilidad self-hosted (Grafana + Loki + Tempo), health endpoints, status page pública (Upptime), Swagger UI (`utoipa` + `utoipa-axum`), load testing (k6), CI/CD, despliegue (Contabo VPS + Cloudflare + NPM + Traefik 2-capas), backups + DR.

Es la "máquina detrás de la máquina": lo que mantiene el sistema corriendo predeciblemente y permite responder a incidentes con datos.

## Dependencias

- **Todos los verticales anteriores:** observabilidad emite señales sobre el resto del sistema. Si no hay sistema corriendo, no hay nada que observar.
- **(Inversa)** Compliance / Legal — las métricas + logs son evidencia para auditorías futuras (GDPR data export, retention policies).

## Hitos (links a tareas canónicas)

- **[Sub-tarea 8.4 — Observability + hardening](fase-8-adfree-plugins-obs.md#sub-tarea-84--observability--hardening)** (Fase 8) — OpenTelemetry, Grafana stack, métricas HTTP ✅ y custom, health endpoints, Upptime, Swagger UI, API `/v2`, k6 load tests.
- **[CI/CD transversal](cross-cutting.md#cicd)** — GitHub Actions (test/clippy/fmt), release workflow multi-arch, sqlx offline builds, Docker cache fixes, prerelease tag handling, Dependabot, auditoría de CVEs con `cargo deny` ✅.
- **[Documentation / DX transversal](cross-cutting.md#documentation--dx)** — rustdoc, CONTRIBUTING.md, dev-setup script.
- **[Deployment transversal](cross-cutting.md#deployment)** — VPS Contabo, Cloudflare DNS + R2, NPM al borde + Traefik interno (ADR 0010), docker-rollout, backup automatizado, DR runbook, restore test.
- **[Compliance / Legal transversal](cross-cutting.md#compliance--legal)** — TOS scraping, Privacy + ToS, GDPR data export, cookie consent.
- **[Scheduler abstraction wishlist](cross-cutting.md#scheduler-abstraction-wishlist)** — trait + adaptadores externos post-Fase 8.

## Specs relevantes

- [`12-observability`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/12-observability.md) — tracing + métricas + logs structured.
- [`14-infrastructure`](../specs/14-infrastructure.md) — VPS + redes + replicas + zero-downtime.

## Decisiones congeladas relevantes

- [ADR 0007](../decisions/0007-only-free-tools.md) — política solo OSS / free-tier permanente / procesadores fee-transaccional.
- [ADR 0008](../decisions/0008-infrastructure.md) — Contabo + Cloudflare + Docker Compose (parcialmente superseded por ADR 0010 en proxy).
- [ADR 0010](../decisions/0010-proxy-two-tier.md) — NPM al borde + Traefik interno per-stack.
