# Vertical 3 — Auth + Quotas

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 17 | 15 | 2 | 88% | 🟡 En progreso |
<!-- resumen-totales:end -->

> Cuenta: Fase 4 completa.

## Alcance

Sistema de identidad y control de acceso: JWT (acceso 15min + refresh 30d), API keys con prefix/hash SHA-256, scopes, rate limiting global pre-auth + quotas por plan (Redis INCR), middleware `quota_guard`, endpoints de signup/login/me/keys.

Es el gate que separa el tier Free (ratelimited) del paid (Pro/Developer). Sin esto no hay monetización.

## Dependencias

- **Vertical 1 (Persistencia + Providers):** tablas `users`, `api_keys`, `usage_counters`, `plans` viven en la misma DB.
- **Vertical 2 (Cache):** quota counters viven en Redis caliente con flush periódico a `usage_counters`.
- **(Inversa)** Vertical 4 (Billing) — requiere usuarios + plans para suscribirlos.

## Hitos (links a tareas canónicas)

- **[Auth + límites + trials](fase-4-auth-limites.md)** (Fase 4; faltan verificación de email y recuperar contraseña) — JWT, argon2, API keys, extractors, `quota_guard`, endpoints `/auth/*` y `/me/*`, trial expiry, configurable limits, admin endpoints.

## Pre-requisitos para cerrar la Fase 4

- ADR de email provider (Postfix / Mailtrap / SES) — bloqueante para email verification + forgot-password.

## Specs relevantes

- [`09-auth`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/09-auth.md) — JWT + API keys + scopes.
- [`04-rest-api`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/04-rest-api.md) — convenciones REST + RFC 7807 errors.

## Playbook

- [`new-endpoint`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/playbooks/new-endpoint.md) — añadir endpoints autenticados.
