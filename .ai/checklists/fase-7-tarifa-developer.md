# Fase 7 — Tarifa Developer / Distribuidor

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

**Specs:** [10-billing](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md) sección "Developer License".

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 10 | 0 | 10 | 0% | 🔲 Por iniciar |
<!-- resumen-totales:end -->

- [ ] [P0/C2] Migration: developer_licenses, licensed_keys
- [ ] [P0/C1] Config global `min_licenses_for_developer_tier` (env var o settings table, default 3 o 5)
- [ ] [P0/C3] Lógica de qualification: usuario con >= N licencias activas → unlock Developer pricing
- [ ] [P0/C2] Pricing escalonado opcional: 3-9 = 5% off, 10-49 = 15% off, 50+ = 25% off
- [ ] [P0/C3] Endpoints `/me/license/keys` (CRUD subkeys con scope geográfico)
- [ ] [P0/C3] Endpoint `/me/license/usage` (uso desagregado por subkey)
- [ ] [P1/C3] Endpoint `/me/license/clients` (gestión cliente final del distribuidor)
- [ ] [P1/C3] Billing agregado: dev paga total, subkeys consumen bucket compartido
- [ ] [P2/C2] Admin endpoint: ajustar `min_licenses` sin redeploy
- [ ] [P1/C3] Tests: revocación propaga a Redis < 1s, scope geográfico bloquea correctamente
