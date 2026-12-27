# Vertical 1 — Persistencia + Providers

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 57 | 55 | 2 | 96% | 🟡 En progreso |
<!-- resumen-totales:end -->

> Cuenta: Fase 1: tareas 1.0, 1.1 (sin cache), 1.3 y 1.4.

## Alcance

Capa de persistencia (PostgreSQL + sqlx) y abstracción de proveedores de tasas (trait `ExchangeProvider` + registry). Cubre desde el schema base hasta el primer scraper (BCV) y los providers adicionales por país. Es el cimiento del sistema: sin esto, no hay data para servir, cachear ni mostrar.

## Dependencias

- **Vertical 2 (Cache + Scheduler + Importer):** el scheduler consume providers; el importer escribe en las mismas tablas; el cache invalida basado en publicaciones.
- **(Inversa)** todos los demás verticales dependen de este (auth, billing, distribuciones, clientes, etc.) — sin data persistida no hay producto.

## Hitos (links a tareas canónicas)

- **[DB security: role split](fase-1-free-functional-api.md#tarea-11--persistence--provider-abstraction)** (Fase 1, Tarea 1.1) ✅ 2026-05-23 — 4 roles DB-scoped: `_migration` (DDL) + `_app` (CRUD limited) + `_readonly` (SELECT all — BI / replication) + `_public` (SELECT solo en tablas user-facing). Init script docker + schema `app` dedicado + DEFAULT PRIVILEGES con `FOR ROLE` explícito + `REVOKE ALL FROM PUBLIC` + `DB_MIGRATE_URL` separado.
- **[Docker secrets en rest-api (`*_FILE`)](fase-1-free-functional-api.md#tarea-11--persistence--provider-abstraction)** (Fase 1, Tarea 1.1) — soporte `DB_PASSWORD_FILE` / `DB_MIGRATE_PASSWORD_FILE` / `CACHE_PASSWORD_FILE` para leer passwords desde `/run/secrets/*` y eliminar duplicación con `env_template.env`. Posterior al role split.
- **[Persistence + provider abstraction](fase-1-free-functional-api.md#tarea-11--persistence--provider-abstraction)** (Fase 1, Tarea 1.1) — DB schema (countries, currencies, providers, rates, attempts, holidays, provider_currencies) + módulos `src/db/` + `src/providers/` + BcvProvider funcional.
- **[Repository + service layers](fase-1-free-functional-api.md#tarea-11--persistence--provider-abstraction)** (Fase 1, Tarea 1.1) ✅ — `src/repository/rates_repo.rs` + `src/services/rate_service.rs` + refactor de handlers para leer DB/cache first.
- **[Multi-country expansion](fase-1-free-functional-api.md#tarea-13--multi-country-expansion)** (Fase 1, Tarea 1.3) — providers AR/BCRA, CO/Banrep, MX/Banxico + seeds adicionales.
- **[AppState refactor](fase-1-free-functional-api.md#tarea-11--persistence--provider-abstraction)** (Fase 1, Tarea 1.1) ✅ — inyectar `PgPool` + `RedisConn` + `ProviderRegistry` en AppState para que handlers/scheduler los consuman.

## Specs relevantes

- [`02-database`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/02-database.md) — schema completo + convenciones.
- [`03-orm`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/03-orm.md) — sqlx queries + migrations.
- [`06-providers`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/06-providers.md) — trait `ExchangeProvider`, registry, error model.
