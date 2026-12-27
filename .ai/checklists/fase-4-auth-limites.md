# Fase 4 — Auth + límites + trials

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

**Specs:** [09-auth](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/09-auth.md), [04-rest-api](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/04-rest-api.md). Playbook: [new-endpoint](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/playbooks/new-endpoint.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 17 | 15 | 2 | 88% | 🟡 En progreso |
<!-- resumen-totales:end -->

- [x] [P0/C1] Add deps: jsonwebtoken, argon2, axum-extra (TypedHeader for Authorization) — 2026-10-09: `jsonwebtoken` 9, `argon2` 0.5, `subtle`; el header `Authorization` se parsea a mano (sin `axum-extra`).
- [x] [P0/C2] Migration: users, plans (con solo Free inicial), api_keys, usage_counters — 2026-10-09: `20261009010000_users_and_api_keys.sql` (+ `refresh_tokens`) y `20261009020000_plans_quotas_usage.sql` (plan `free` por defecto 100/día, 1000/mes, 14 días de trial; overrides por usuario y por key).
- [x] [P0/C3] Create `src/auth/jwt.rs` — issue + verify access tokens (15min) — 2026-10-09: HS256, `sub` = `users.uuid`, `iss` validado, solo HS256.
- [x] [P0/C2] Create `src/auth/refresh.rs` — refresh tokens (30d) + revocation — 2026-10-09: en `repository/refresh_tokens_repo.rs`; rotación de un solo uso por familia + detección de reuso (revoca la familia).
- [x] [P0/C2] Password hashing with argon2id (`src/auth/password.rs`) — 2026-10-09: en `spawn_blocking`; hash dummy para igualar el tiempo con emails inexistentes.
- [x] [P0/C3] Create `src/auth/api_key.rs` — gen `xrk_live_<prefix>_<secret>`, SHA-256 hash — 2026-10-09.
- [x] [P0/C3] Extractor `UserAuth(user_id, role)` via FromRequestParts — 2026-10-09: relee el usuario en cada request (un ban aplica al instante).
- [x] [P0/C3] Extractor `AuthApiKey(ApiKeyContext)` with Redis cache lookup — 2026-10-09: cache `auth:key:{prefix}` 60 s (Redis o in-memory), comparación en tiempo constante; aún no aplicado a `/v1/*` (va con `quota_guard`).
- [x] [P0/C4] Middleware `quota_guard` — INCR Redis daily/monthly buckets → 429 if exceeded — 2026-10-09: `auth::access::v1_access` sobre `/v1/*`; contadores por usuario (las keys no multiplican la cuota) y por key con cap propio; `Retry-After` + `X-RateLimit-*`; fail-open si el cache falla. `/v1` sigue abierto sin key.
- [x] [P0/C2] Pre-auth rate limit with `tower_governor` (IP-based, anti-abuse) — 2026-10-09: ventana fija por minuto en el cache (Redis compartido entre réplicas) en lugar de `tower_governor` (estado por proceso); IP real vía `TRUSTED_PROXY_HOPS`. Aplica a `/v1` anónimo y a `/auth/*`.
- [x] [P0/C3] Endpoints: `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout` — 2026-10-09.
- [x] [P0/C3] Endpoints: `/me`, `/me/keys` (GET/POST/DELETE), `/me/usage` — 2026-10-09.
- [x] [P1/C3] Trial expiry mechanism: configurable days, after N days falls to Free limit — 2026-10-09: `plans.trial_days` → `users.trial_ends_at` al registrarse; durante el trial no aplican límites de usuario (sí los caps por key).
- [x] [P1/C2] Configurable limits per user/key/IP (admin endpoints to modify) — 2026-10-09: `/admin/plans`, `/admin/users/{id}/limits`, `/admin/api-keys/{id}/limits`; límites por IP vía env (`RATE_LIMIT_*`).
- [x] [P2/C3] Admin endpoints: `/admin/users` (list, ban, change role) — 2026-10-09: + RBAC normalizado (`roles`, `permissions`, `role_permissions`, `user_roles`, 5 roles seed) con un permiso por ruta en `/admin/*`; `ADMIN_API_TOKEN` queda como break-glass. Suspender/banear revoca sesiones y keys al instante.
- [ ] [P1/C3] Email verification flow (cuando se decida email provider — ver riesgo abajo)
- [ ] [P1/C2] Forgot password flow

> **Bloqueante a decidir antes:** email provider (Postfix self-hosted vs Mailtrap free vs AWS SES pay-as-you-go). Abrir ADR cuando se llegue a esta fase.
