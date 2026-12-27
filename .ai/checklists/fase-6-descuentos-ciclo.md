# Fase 6 — Descuentos por ciclo de facturación

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

**Doc:** [`../context/financial-projections.md`](../context/financial-projections.md) sección pricing por ciclo.

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 7 | 0 | 7 | 0% | 🔲 Por iniciar |
<!-- resumen-totales:end -->

- [ ] [P0/C1] Migration: add `billing_cycle` ENUM (`monthly`, `quarterly`, `semiannual`, `annual`) to subscriptions
- [ ] [P0/C2] Configurar 4 price IDs en Stripe (uno por ciclo) + en MercadoPago
- [ ] [P0/C2] Lógica de descuento en checkout: mensual 0%, trim 10%, sem 15%, anual 20%
- [ ] [P1/C3] Checkout UI muestra 4 ciclos con savings calculados ("ahorrá $12 con anual")
- [ ] [P1/C2] Default sugerido: semestral (lock-in vs margen, ver financial-projections.md)
- [ ] [P2/C2] Refund policy en cancelación mid-ciclo (decidir: prorrateado vs no-refund)
- [ ] [P1/C2] Tests: checkout trim/sem/anual + Stripe webhook handling
