# Vertical 4 — Billing + Suscripciones

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 18 | 0 | 18 | 0% | 🔲 Por iniciar |
<!-- resumen-totales:end -->

> Cuenta: Fases 5 y 6.

## Alcance

Planes de pago (Free / Pro flat / Developer), suscripciones, integración con procesadores de pago (Stripe + MercadoPago), webhooks de billing entrantes (no confundir con Vertical 6), ciclos de facturación (mensual / trimestral / semestral / anual con descuentos), grace periods + downgrade automático.

Es el motor de revenue: convierte usuarios Free en MRR.

## Dependencias

- **Vertical 3 (Auth + Quotas):** users + plans + usage_counters ya existen; las suscripciones cambian el plan_id del usuario.
- **(Procesadores externos):** Stripe + MercadoPago — única excepción a ADR 0007 ("solo OSS / free-tier permanente") porque son fee-transaccionales, no SaaS subscripción.
- **(Inversa)** Vertical 5 (Plugins + Distribuciones) — cuando se vende plugin, se emite plugin_key cuyo billing aterriza acá.

## Hitos (links a tareas canónicas)

- **[Plan Pro flat](fase-5-plan-pro-flat.md)** (Fase 5) — Stripe + MercadoPago + webhook receivers + endpoints `/me/subscription/*` + cron de downgrade past_due.
- **[Descuentos por ciclo](fase-6-descuentos-ciclo.md)** (Fase 6) — billing_cycle enum, 4 price IDs por procesador, lógica de descuento (10/15/20%), UI de checkout, default semestral.

## Specs relevantes

- [`10-billing`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md) — modelo de planes + quotas + Developer License.
- [`context/financial-projections.md`](../context/financial-projections.md) — números target (break-even, scenarios A/B/C/D).
- [`context/monetization.md`](../context/monetization.md) — modelo de negocio resumido.
