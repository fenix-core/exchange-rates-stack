# Vertical 2 — Cache + Scheduler + Importer

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 48 | 37 | 11 | 77% | 🟡 En progreso |
<!-- resumen-totales:end -->

> Cuenta: Fase 1: cache de 1.1, tareas 1.2 y 1.5; wishlist del scheduler (transversal).

## Alcance

Infraestructura "fría/caliente" alrededor de los rates: cache (in-memory por default, Redis opcional vía `CACHE_IS_EXTERNAL=Y`), scheduler de fetches periódicos (jueves/viernes BCV, intraday otros), motor declarativo de `validity_rule`, e importador histórico bulk (CSV/TSV/PSV/TXT).

Cubre la "máquina" que mantiene los datos frescos sin intervención humana y permite cargar décadas de histórico en lotes.

## Dependencias

- **Vertical 1 (Persistencia + Providers):** el scheduler invoca providers vía registry y persiste vía repositorios. El motor de validity_rule lee `providers.validity_rule` JSONB.
- **(Inversa)** Vertical 6 (Webhooks + Alertas) — emite eventos cuando el scheduler detecta cambios.

## Hitos (links a tareas canónicas)

- **[Cache module + integration](fase-1-free-functional-api.md#tarea-11--persistence--provider-abstraction)** (Fase 1, Tarea 1.1 — items de cache) ✅ 2026-06-05 — `src/cache/` con InMemory + Redis backends, build_cache() factory, integration tests Redis listos (10 tests `#[ignore]` validados contra el contenedor bundled, opt-in vía `cargo test -- --ignored integration_tests`).
- **[Scheduler + retries + importer](fase-1-free-functional-api.md#tarea-12--scheduler-retries-importer)** (Fase 1, Tarea 1.2) — `src/scheduler/`, Redis lock SETNX, motor `validity.rs` declarativo, importer streaming, endpoint `/history`.
- **[Native bulk formats per provider — declarative + versioned](fase-1-free-functional-api.md#tarea-12--scheduler-retries-importer)** (Fase 1, Tareas 1.2 y 1.3) — extensión declarativa de spec 08-importer: tabla `bulk_format_versions` con `spec` JSONB que describe metadata + columnas (`position`, `source_name`, `type`, `format`, `maps_to`, `required`, `notes`). Dispatcher resuelve la versión correcta por fecha del archivo (`introduced_date`/`deprecated_date`); motor genérico `native_parser` interpreta el JSONB sin código Rust por provider. Bancos centrales (BCV, BCRA, Banrep, Banxico) que cambien su formato publican v2 manteniendo v1 con `deprecated_date` — archivos legacy siguen parseables.
- **[Scheduler abstraction wishlist](cross-cutting.md#scheduler-abstraction-wishlist)** (cross-cutting, P3) — trait `SchedulerBackend` + adaptadores externos (dkron, rundeck, n8n, airflow) para escenarios post-MVP.

## Specs relevantes

- [`05-cache`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/05-cache.md) — convenciones de keys + TTL dinámico (ADR 0004).
- [`07-scheduler`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/07-scheduler.md) — tokio-cron-scheduler + flujo retry.
- [`08-importer`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/08-importer.md) — formatos CSV/TSV/PSV/TXT + streaming.
- [`13-domain-rules`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/13-domain-rules.md) — motor de `validity_rule` con 5 tipos: `immediate`, `next_business_day`, `publish_for_window`, `fixed_period`, `intraday`.
