# Vertical 5 — Plugins + Distribuciones

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 14 | 0 | 14 | 0% | 🔲 Por iniciar |
<!-- resumen-totales:end -->

> Cuenta: Fase 7 y sub-tarea 8.2.

## Alcance

Canales de distribución B2B: tarifa Developer (revendedor que emite subkeys a sus clientes con scope geográfico), plugins Shopify y PrestaShop (cobro one-time o subscription en el marketplace, sin auth-by-user), licensed_keys con billing agregado, scope geográfico por subkey, revocación con propagación rápida.

Permite multiplicar el alcance del producto vía partners sin que cada cliente final se registre individualmente.

## Dependencias

- **Vertical 3 (Auth + Quotas):** licensed_keys siguen siendo API keys con scopes; reutiliza el `quota_guard` middleware.
- **Vertical 4 (Billing + Suscripciones):** developer paga billing agregado; activación de plugin valida `purchase_token` del marketplace y emite plugin_key.
- **(Stacks externos):** plugin Shopify vive en repo Node/Remix; plugin PrestaShop vive en repo PHP. Stack desconocido para owner → riesgo a evaluar antes de Fase 8.

## Hitos (links a tareas canónicas)

- **[Tarifa Developer / Distribuidor](fase-7-tarifa-developer.md)** (Fase 7) — migrations developer_licenses + licensed_keys, qualification logic, pricing escalonado, endpoints `/me/license/*`, billing agregado.
- **[Sub-tarea 8.2 — Plugins](fase-8-adfree-plugins-obs.md#sub-tarea-82--plugins-repos-separados)** (Fase 8) — endpoint `/plugins/{shopify|prestashop}/activate`, plugin_keys table, repos separados para los plugins.

## Specs relevantes

- [`10-billing`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md) — sección Developer License + plugin keys.
