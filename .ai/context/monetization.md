# monetization.md — Modelo de negocio

> Resumen del modelo de monetización. Detalles de implementación en [`../specs/10-billing.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md). Detalles estratégicos y phase-out en [`../ROADMAP.md`](../ROADMAP.md). Proyecciones financieras concretas (break-even, revenue por escenario, recuperación de labor) en [`financial-projections.md`](financial-projections.md).

## Tres canales de ingreso

### 1. API SaaS directo (suscripciones)

Para devs y empresas que consumen la API.

| Plan | Precio sugerido | Daily | Monthly | Países | Subkeys |
|---|---|---|---|---|---|
| Free | USD 0 | 100 | 1,000 | 1 | 0 |
| Pro | USD 15/mes | ilimitado fair-use | ilimitado | hasta 5 | 0 |
| Developer | USD 99/mes | ilimitado | ilimitado | configurable | 50 |
| Enterprise | USD 499+/mes | ilimitado | ilimitado | global | ilimitado |

**Geographic licensing:** acceso por país es independiente. Pago Pro para VE no incluye AR — son cargos separados (USD ~5/mes por país adicional).

### 2. Plugins (Shopify, PrestaShop, WooCommerce)

Modelo distinto: el usuario paga al **marketplace** (no a nosotros como suscripción API).

- Plugin instalado → activación con `purchase_token`.
- Backend emite API key con scope limitado.
- **Sin quota individual** — costo absorbido por nuestro precio del plugin.
- Shopify retiene 20% del revenue del plugin.
- PrestaShop addons: one-time + opcional mantenimiento anual.

### 3. App móvil + Web pública (publicidad)

Para usuarios finales (consultar tasas).

- **Free:** AdSense / AdMob (banners + intersticiales).
- **Paid ad-free:** USD 1.99 one-time o USD 0.99/mes (IAP móvil; flag `ad_free` en cuenta web).
- **Notificaciones premium:** USD 2.99/mes — alertas push cuando una tasa supera umbral.

## Otras vías exploradas (Fase 6)

1. **Data licensing histórica B2B** — dumps CSV/Parquet a fintechs/universidades.
2. **Widgets white-label embebibles** — `<script>` para blogs de noticias.
3. **Bot Telegram/WhatsApp/Discord premium** — alertas + comparativas.
4. **Afiliación a remesadoras** — comisión por conversión (Reserve, Zinli, Wise, Binance P2P).
5. **API de conversión enriquecida** — `/v1/convert` con fees + predicción ML.
6. **Reportes B2B PDF mensuales** — análisis de volatilidad por país.
7. **Marketplace de proveedores comunitarios** — terceros publican scrapers, revenue share.
8. **Tier Enterprise** — SLA 99.95%, IP whitelisting, on-premise.
9. **Conectores contables** — Profit Plus, SAP B1, Odoo, QuickBooks.
10. **Sponsorship de fuentes** — exchanges pagan por destacarse.

## Restricciones clave

### Pagos en Venezuela

Stripe **no opera en VE**. Opciones:

- MercadoPago (LATAM general).
- Stripe vía LLC USA (si hay entidad legal allá).
- BinancePay / USDT.
- Reserve, Zinli (enfocadas a remesas a VE).

**Decisión pendiente** — ver `ROADMAP.md` riesgos #2.

### Legalidad scraping

Revisar TOS de BCV y otros bancos centrales. Tener fallback manual si bloquean IP.

### Compliance

Apuntar a GDPR-friendly desde el inicio aunque VE no aplique (clientes EU futuros).

## Métricas de negocio a trackear (post-Fase 3)

- MRR (Monthly Recurring Revenue) por plan.
- Churn por plan.
- Conversion rate Free → Pro.
- ARPU (Average Revenue Per User).
- Costo de adquisición (CAC) por canal.
- LTV/CAC.
- Active webhooks count.
- Plugin installs por marketplace.
- Ad eRPM (móvil + web).
