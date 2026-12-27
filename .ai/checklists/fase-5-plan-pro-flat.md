# Fase 5 — Plan Pro flat (precio único)

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

**Specs:** [10-billing](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 11 | 0 | 11 | 0% | 🔲 Por iniciar |
<!-- resumen-totales:end -->

- [ ] [P0/C1] Add deps: stripe-rust (oficial o async-stripe), hmac, sha2
- [ ] [P0/C2] Migration: subscriptions table
- [ ] [P0/C2] Seed: plan `pro` (precio único, ej. $5/mo flat fair-use)
- [ ] [P0/C3] Stripe integration `src/billing/stripe.rs` — create checkout session, manage subscriptions
- [ ] [P0/C4] MercadoPago client custom (no hay crate oficial Rust maduro)
- [ ] [P0/C3] Webhook receiver `POST /webhooks/stripe` — verify HMAC signature + idempotency
- [ ] [P0/C3] Webhook receiver `POST /webhooks/mercadopago`
- [ ] [P0/C3] Endpoints: `/me/subscription/checkout`, `/me/subscription/cancel`, `/me/subscription`
- [ ] [P0/C3] Cron job: `subscriptions.status=past_due` → grace 3 days → downgrade to Free
- [ ] [P1/C2] Tests: webhook idempotency, subscription lifecycle transitions
- [ ] [P2/C2] Admin dashboard: list subscriptions, manual override
