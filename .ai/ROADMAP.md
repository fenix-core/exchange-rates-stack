# Roadmap — Exchange Rates API

> Plan global del proyecto: **qué** se construye, **cuándo** y **por qué**. Para detalles técnicos de **cómo** implementar cada pieza, ver [`specs/`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai/specs). Para el **tracking operacional** (subtareas con prioridad/complejidad, qué está done vs pending), ver [`checklist.md`](checklist.md) (vista cronológica por fase) o [`checklist-vertical.md`](checklist-vertical.md) (vista organizativa por dominio).

## Contexto

`exchange-rates-api` es hoy un microservicio Rust + Actix-web stateless con **un solo proveedor** (BCV de Venezuela) que scrapea HTML en cada request. Faltan persistencia, cache, scheduler, autenticación, monetización y todo lo que convierte un scraper aislado en un SaaS multi-país. La Fase 1 incluye la migración del framework HTTP a **Axum** como Tarea 0 (ver [ADR 0005](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/decisions/0005-framework-axum.md)).

Los `RateResponse` (en `src/models.rs`) ya declaran campos `previous_rate`, `percent_difference`, `amount_difference` y `status` — pero siempre devuelven cero porque no hay histórico para comparar. El roadmap parte de ese gap: hay que cimentar persistencia + abstracción de proveedores antes que cualquier feature comercial sea viable.

Este roadmap cubre los **13 requisitos de producto**:

1. Proveedores extensibles (multi-país, multi-banco, multi-fuente)
2. Persistencia de tasas en PostgreSQL
3. Scheduler por proveedor (cron específico)
4. Retries con backoff configurables
5. Indicadores de cambio (subió/bajó, % y monto vs anterior)
6. Cache Redis
7. Importador masivo histórico (CSV/TSV/PSV/TXT)
8. Suscripciones (Free/Pro/Developer License con scope geográfico)
9. Plugins PrestaShop/Shopify (key emitida por compra del plugin, no por suscripción API)
10. App móvil + web con publicidad (o pago para quitar ads)
11. Otras vías de monetización (≥5 propuestas)
12. Histórico por rango de fechas con filtro de fuente
13. Regla especial Venezuela: BCV publica jueves 16:00 (vigencia vie 00:00 → lun 07:59) y viernes 16:00 (vigencia lun 08:00 → próxima publicación)

---

## Política de herramientas

**Solo OSS, free-tier permanente o procesadores transaccionales.** Ver [ADR 0007](decisions/0007-only-free-tools.md). En la práctica:

- ✅ OSS self-hosted: PostgreSQL, Redis, Grafana stack, MinIO, etc.
- ✅ Free tier permanente: Cloudflare (DNS/WAF), GitHub Actions, Docker Hub (Docker registry).
- ✅ Procesadores fee-transaccional: Stripe, MercadoPago, BinancePay (cero costo si no hay ingresos).
- ✅ Ad networks: AdSense, AdMob (revenue share, sin cuota fija).
- ❌ Clerk, Auth0, Datadog, NewRelic, Sentry SaaS, Logtail, Better Uptime, etc.

Cualquier dependencia/servicio nuevo se evalúa contra esta regla **antes** de adoptarlo.

---

## Decisiones arquitectónicas transversales

### 1. Trait `ExchangeProvider`

Toda fuente nueva (banco central, casa de cambio, exchange) implementa este trait. Detalle completo en [`specs/06-providers.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/06-providers.md).

```rust
// Estático, sin I/O: metadata, monedas, cron, validez, lados, TTL, alias.
pub trait ProviderDescriptor: Send + Sync { /* … */ }

#[async_trait]
pub trait RateFetcher: Send + Sync {
    async fn fetch(&self, ctx: &FetchContext) -> Result<Vec<RawRate>, ProviderError>;
}

/// Unión de ambos (impl blanket): lo que guarda el registry.
pub trait ExchangeProvider: ProviderDescriptor + RateFetcher {}
```

`ProviderRegistry` (`Arc<HashMap<String, Arc<dyn ExchangeProvider>>>`) compartido vía `AppState`. **Toda tasa monetaria usa `rust_decimal::Decimal`**, nunca `f64` — ver [`decisions/0002-decimal-precision.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/decisions/0002-decimal-precision.md).

### 2. Esquema PostgreSQL

Schema completo con DDL en [`specs/02-database.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/02-database.md). Tablas principales:

| Tabla | Propósito |
|---|---|
| `countries` | Catálogo ISO2 + timezone + holidays_calendar |
| `currencies` | Catálogo monedas + decimales soportados |
| `providers` | Configuración por fuente: cron, retry_policy, validity_rule (JSONB) |
| `rates` | Histórico — UNIQUE `(provider_id, currency, published_at)` |
| `rate_fetch_attempts` | Auditoría de retries |
| `holidays` | Días feriados por país |
| `users`, `plans`, `subscriptions` | Cuentas + planes |
| `api_keys` | Keys con scopes + países permitidos |
| `developer_licenses`, `licensed_keys` | Reventa B2B |
| `plugin_keys` | Keys emitidas por plugins (sin suscripción API) |
| `usage_counters` | Espejo persistente de quotas (Redis caliente) |
| `webhooks`, `webhook_deliveries`, `alert_rules` | Eventos y alertas |
| `bulk_imports` | Tracking importaciones |

### 3. Cache Redis

Detalle en [`specs/05-cache.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/05-cache.md):

- `rate:{provider}:{base}:{quote}:current` → JSON, TTL = `valid_until - now()`.
- `rate:{provider}:{base}:{quote}:{YYYY-MM-DD}` → snapshot, TTL 24h.
- `quota:{api_key_id}:{YYYYMMDD}` y `:{YYYYMM}` → INCR + EXPIRE.
- `lock:fetch:{provider_id}` → SETNX para evitar fetches concurrentes.
- `auth:key:{prefix}` → cache 60s del lookup de api_key.

### 4. Scheduler

`tokio-cron-scheduler` con configuración **en DB** (no en código). Detalle en [`specs/07-scheduler.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/07-scheduler.md). Cada job: lock Redis → `fetch()` → si `source_hash` no cambió, reintenta con backoff exponencial → persiste → invalida cache → emite eventos.

### 5. Regla de validez declarativa (genérica)

`validity_rule` en JSONB permite modelar la particularidad VE jueves/viernes y otras similares **sin hardcodear**. Ejemplo completo en [`specs/13-domain-rules.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/13-domain-rules.md). Decisión racionalizada en [`decisions/0003-validity-rule-jsonb.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/decisions/0003-validity-rule-jsonb.md).

---

> **Nota sobre el reordenamiento (2026-05-03):** la secuencia de fases se reordenó para priorizar **producto funcional gratis primero**, luego **canales de consumo (web + mobile con ads)** que generan ingresos antes de monetizar la API directamente, y finalmente la complejidad de **billing por capas** (limits → flat → ciclos → distribuidor → ad-free).

## Fase 1 — Free functional API (Mes 1-3)

**Objetivo:** API gratuita, sin límites, operativa y funcional. Foundation técnica completa SIN auth ni billing.

### Tarea 0 — Migrar Actix-web → Axum ✅ COMPLETADO (2026-05-03)

Ver [ADR 0005](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/decisions/0005-framework-axum.md). Estado: handlers migrados, `cargo build` limpio, scraping funcional. Detalles técnicos consolidados en commit dedicado.

### Tarea 1 — Persistencia + abstracción de proveedores

**Entregables:**
- `src/providers/mod.rs` — trait `ExchangeProvider`, `ProviderRegistry`, errores tipados.
- `src/providers/ve/bcv.rs` — refactor de `src/scrapers/ve/bcv_scraper.rs` implementando el trait.
- `src/db/mod.rs` con `sqlx::PgPool`; migraciones iniciales (countries, currencies, providers, rates, rate_fetch_attempts).
- `src/cache/mod.rs` con `redis::aio::ConnectionManager`.
- `src/repository/rates_repo.rs` — `insert_rate`, `latest_rate`, `previous_rate`, `history_range`.
- `src/services/rate_service.rs` — calcula `previous_rate`, `percent_difference`, `amount_difference`, `status` reales.
- `docker-compose.yaml`: añadir `postgres:16` y `redis:7` con healthchecks.
- Migrar `f64` → `rust_decimal::Decimal` en `src/models.rs`.
- Refactor handlers BCV: leer DB/cache primero, scrape solo si fallback.
- Seeds: BCV + monedas USD/EUR/CNY/RUB/TRY + país VE.

### Tarea 2 — Scheduler, retries e importador histórico

**Entregables:**
- `src/scheduler/mod.rs` con `tokio-cron-scheduler`.
- `src/scheduler/job.rs` — wrapper que aplica `retry_policy`, registra en `rate_fetch_attempts`.
- `src/providers/validity.rs` — motor declarativo de `validity_rule` (regla VE jueves/viernes).
- `src/importer/mod.rs` — parser unificado CSV/TSV/PSV/TXT.
- Endpoints admin: `POST /admin/providers/{code}/import`, `GET /admin/imports/{id}`.
- CLI binario opcional `src/bin/importer.rs` para imports offline.
- Endpoint público: `GET /v1/{country}/{provider}/{currency}/history?from=&to=&granularity=`.
- Tabla `holidays` + seeds VE.

### Tarea 3 — Multi-país (expansión geográfica)

- Nuevos providers (al menos 3 implementados): AR (BCRA), CO (Banrep), MX (Banxico), PE (BCRP), CL (BCCh).
- Generalizar rutas a `/v1/{country_iso2}/{provider_code}/{currency}` (parametrizado).
- Catalogar países en tabla `countries`, providers en `providers`.

**Specs relevantes:** [01-framework](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/01-framework.md), [02-database](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/02-database.md), [03-orm](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/03-orm.md), [04-rest-api](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/04-rest-api.md), [05-cache](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/05-cache.md), [06-providers](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/06-providers.md), [07-scheduler](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/07-scheduler.md), [08-importer](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/08-importer.md), [13-domain-rules](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/13-domain-rules.md).

**Requisitos cubiertos:** 1, 2, 3, 4, 5, 6, 7, 12, 13.

**Verificación:**
- `GET /v1/ve/bcv/usd` retorna tasa con `previous_rate`, `status`, `percent_difference` reales.
- Scheduler dispara fetch BCV jue/vie 16:00 VE; tasa publicada jueves marca `valid_until = lunes 07:59`.
- Import CSV con 5 años de histórico < 5 min.
- ≥3 países activos con scheduler propio.
- `/history?from=...&to=...` devuelve serie correcta.

**Estado al cierre de Fase 1:** API completamente funcional, sin restricciones, abierta al público.

---

## Fase 2 — Web frontend con publicidad (Mes 3-5, repo separado)

**Objetivo:** canal de consumo masivo + primera línea de revenue (ads). Construido en repo separado `exchange-rates-web` que consume la API pública.

**Entregables (repo `exchange-rates-web`):**
- Stack: **Nuxt 4 (SSR + SPA) + Nuxt UI**, con BFF en Nitro que cachea la API y la protege con captcha (decidido 2026-10-10 — ADR 0001 del repo web; Next.js y Leptos descartados).
- Landing page con SEO optimizado (sitemap dinámico, OG tags, schema.org `ExchangeRateSpecification`).
- Dashboard de tasas con gráficos históricos (`chart.js` o `plotly`).
- Calculadora de conversión interactiva.
- Comparativa entre fuentes (BCV vs paralelo, BCV vs USDT, etc.).
- Integración **AdSense / Ezoic** desde el día 1 (cero setup en este momento desde código rust).
- Endpoint en API: `GET /v1/public/widget/{country}/{provider}` optimizado (CDN-friendly, ETag).
- Captcha anti-bots (Cloudflare Turnstile o reCAPTCHA v3): la web no debe ser un espejo gratis de la API paga y el tráfico de bots arriesga la cuenta AdSense.
- Hosting: VPS Contabo vía Docker (imagen publicada en Docker Hub en cada Release). Alternativa gratuita: Cloudflare Pages con `NITRO_PRESET=cloudflare_pages`.

**Requisitos cubiertos:** 10 (parcial — solo web, mobile en Fase 3).

**Verificación:**
- Lighthouse mobile > 90 en landing.
- Widget embebible con 1 línea de `<iframe>`.
- Primer dollar de revenue por ads (incluso $1 valida el funnel).
- Tráfico orgánico medido en GA4 / Plausible / Cloudflare Analytics.

---

## Fase 3 — Mobile app con publicidad (después de la Fase 2, repo separado)

**Objetivo:** segundo canal de consumo y segunda línea de ingresos. Repo [`exchange-rates-app`](https://github.com/fenix-core/exchange-rates-app).

**Orden:** la web va primero. Es más fácil de publicar y corregir, y lo validado ahí se traslada a la app, que mientras tanto queda en definición.

**Entregables:** los define el [plan de entregas de la app](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/specs/12-delivery-plan.md).
- MVP en Flutter: tasas, diferencias y calculadora mixta, como APK directo.
- Play Store después del MVP; App Store con historial y gráficas.
- **AdMob: un solo banner**, sin intersticiales, y opción de quitarlo por USD 0,99. Premium por USD 0,49 al mes, 2,99 al año o 5,99 de por vida ([ADR 0004 de la app](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/decisions/0004-minimal-ads-and-pricing.md), propuesto).
- Sin cuentas de usuario: consume la API pública.

**Requisitos cubiertos:** 10 (completo: web + mobile con ads).

**Verificación:**
- App publicada en Play Store y App Store.
- Primer ingreso de la app medido.

---

## Fase 4 — Auth + límites + trials (Mes 6-8)

**Objetivo:** identificación de usuarios + cuotas configurables. **Esta fase introduce auth pero NO billing aún** — todo sigue siendo gratis con límites razonables.

**Entregables:**
- `src/auth/mod.rs` — JWT con `jsonwebtoken`; hashing con `argon2` (self-hosted, ver [ADR 0007](decisions/0007-only-free-tools.md)).
- `src/auth/api_key.rs` — formato `xrk_live_<prefix>_<secret>`, hash SHA-256, lookup O(1) por prefix.
- Extractors Axum: `AuthApiKey`, `UserAuth` (JWT).
- Endpoints: `POST /auth/register|login|refresh`, `GET/POST/DELETE /me/keys`, `GET /me/usage`.
- **Sistema de límites configurable** (en DB, modificable por admin):
  - Por usuario, por API key, por IP (rate limit pre-auth con `tower_governor`).
  - Daily quota (req/día) y monthly quota (req/mes), ambos configurables.
  - Trial expiry (días) configurable — usuarios nuevos tienen N días de uso "ilimitado" antes de caer al límite gratis.
- Middleware `QuotaGuard` — INCR Redis → si excede, devuelve 429 con `Retry-After`.
- Plan único activo: **Free** (con quota configurable, ej. 1k req/mes).

**Specs relevantes:** [09-auth](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/09-auth.md), [04-rest-api](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/04-rest-api.md).

**Requisitos cubiertos:** 4 (parcial — tracking de uso, sin paid plan aún).

**Verificación:**
- Usuario Free sin trial expirado → req ilimitadas durante el período trial.
- Usuario Free con trial expirado → 1001 requests → 429.
- Web/mobile siguen consumiendo API sin auth (endpoints públicos cacheados se mantienen abiertos para no romper UX).

---

## Fase 5 — Plan pago igualitario (Mes 8-9)

**Objetivo:** primer revenue de suscripciones API. **Un solo precio para todos los usuarios** (sin distinción dev/end-user todavía).

**Entregables:**
- Tabla `plans` con dos entradas: `free` (limited) y `pro` (ilimitado fair-use).
- Tabla `subscriptions` + flujo de checkout.
- Integración **Stripe** (USD global) + **MercadoPago** (LATAM/VE).
- Webhook receivers: `POST /webhooks/stripe`, `POST /webhooks/mercadopago` con idempotencia.
- Endpoints: `POST /me/subscription/checkout`, `POST /me/subscription/cancel`, `GET /me/subscription`.
- Plan **Pro** (precio único, ej. $5/mes) — desbloquea uso ilimitado fair-use, sin límite geográfico (cualquier país soportado).
- Cron diario: `subscriptions.status=past_due` → grace period 3 días → downgrade a Free automático.

**Specs relevantes:** [10-billing](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md).

**Requisitos cubiertos:** 8 (parcial — solo Free + Pro flat).

**Verificación:**
- Checkout MercadoPago sandbox crea subscription.
- Usuario Pro consume sin tope.
- Webhook duplicado es procesado idempotentemente.

---

## Fase 6 — Descuentos por ciclo de facturación (Mes 9-10)

**Objetivo:** mejorar conversión y cash flow vía planes prepagos con descuento.

**Entregables:**
- Extender `plans` o `subscriptions` con campo `billing_cycle` ENUM (`monthly`, `quarterly`, `semiannual`, `annual`).
- Lógica de descuento sobre tarifa base de end-user:
  - Mensual: 0% (precio base)
  - Trimestral: 10% off (cobro único cada 3 meses)
  - Semestral: 15% off (cobro único cada 6 meses)
  - Anual: 20% off (cobro único anual)
- Checkout UI muestra los 4 ciclos con savings calculados ("ahorrá $12 con plan anual").
- Stripe/MercadoPago configurados con los 4 price IDs por moneda.
- Default sugerido en checkout: **semestral** (ver [`context/financial-projections.md`](context/financial-projections.md) sección "Recomendación operativa").

**Specs relevantes:** [10-billing](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md), [`context/financial-projections.md`](context/financial-projections.md).

**Requisitos cubiertos:** 8 (extensión — Free + Pro mensual/trimestral/semestral/anual).

**Verificación:**
- Usuario contrata anual → Stripe cobra precio descontado upfront → subscription `ends_at = now + 12 months`.
- Cancelación al medio ciclo: refund prorrateado o no refund (según política decidida).

---

## Fase 7 — Tarifa distribuidor / desarrollador con mínimo de licencias (Mes 10-12)

**Objetivo:** habilitar canal B2B donde devs/distribuidores compran volumen y obtienen descuento adicional.

**Entregables:**
- Tabla `developer_licenses` con scope geográfico, `min_licenses` (config global, ej. 3 o 5).
- **Regla:** para acceder a tarifa Developer (descuento sobre Pro), el usuario debe contratar **mínimo N licencias activas** simultáneamente. Configurable vía env o tabla `settings`.
- Tabla `licensed_keys` — subkeys emitidas por el dev a sus clientes.
- Endpoints: `/me/license/keys` (CRUD), `/me/license/usage` (uso desagregado por subkey), `/me/license/clients` (gestión de clientes).
- Discount escalonado opcional: 3-9 licencias = 5% off Pro, 10-49 = 15% off, 50+ = 25% off (configurable).
- Billing agregado: el dev paga, las subkeys consumen del bucket compartido (o cada una con su propio sub-bucket).

**Specs relevantes:** [10-billing](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md) sección "Developer License".

**Requisitos cubiertos:** 8 (Developer License completo).

**Verificación:**
- Usuario con 2 licencias intenta upgrade a Developer → bloqueado, mensaje "necesitás mínimo 3 licencias".
- Usuario con 5 licencias → Developer pricing aplicado, descuento visible.
- Revocar subkey → siguiente request con esa key → 401 en < 1s (cache invalidada).

---

## Fase 8 — App pago sin publicidad + extras (Mes 12+)

**Objetivo:** monetización adicional para usuarios mobile premium + features de plataforma.

**Entregables:**
- **App pago sin ads:** in-app purchase Flutter (one-time $1.99 o $0.99/mes). Flag `ad_free=true` en cuenta sincroniza estado en backend.
- Versión web pago sin ads: misma lógica vía web subscription.
- **Plugins** (Shopify, PrestaShop, WooCommerce) — repos separados consumiendo API con `plugin_keys` (sin suscripción API, pago va al marketplace).
- **Webhooks/alerts** para clientes Pro/Developer:
  - `rate.updated`, `rate.threshold_crossed` (alert rules), `provider.fetch_failed`.
  - Firma HMAC-SHA256, reintentos con backoff, dead-letter queue.
- **Observabilidad completa:** `tracing` + OpenTelemetry → Grafana/Loki/Tempo; métricas Prometheus vía `axum-prometheus`.
- Rate limiting global pre-auth con `tower_governor`.
- Status page público (Upptime).
- API `/v2` con breaking changes (rates como decimal string).
- Swagger UI en `/docs` (utoipa).

**Specs relevantes:** [10-billing](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/10-billing.md), [11-webhooks](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/11-webhooks.md), [12-observability](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/12-observability.md).

**Requisitos cubiertos:** 9 (plugins), 11 (extras de monetización), hardening.

**Verificación:**
- IAP móvil sandbox aprobado, flag `ad_free` propaga al backend.
- Plugin Shopify de prueba consume tasa BCV.
- Webhook firma HMAC verificable.
- SLO 99.9% medido, Grafana muestra métricas, `/docs` Swagger UI completo.

---

## Resumen visual de fases

| Fase | Mes | Foco | Genera revenue |
|---|---|---|---|
| 1 | 1-3 | API libre funcional (free, sin auth) | ❌ Solo costos |
| 2 | 3-5 | Web frontend + ads | ✅ Ad revenue web |
| 3 | 4-6 | Mobile app + ads (paralelo Fase 2) | ✅ Ad revenue mobile |
| 4 | 6-8 | Auth + límites configurables + trials | ❌ (preparación) |
| 5 | 8-9 | Plan Pro flat (precio único) | ✅ Subscriptions API |
| 6 | 9-10 | Descuentos trimestral/semestral/anual | ✅ Mejor cash flow |
| 7 | 10-12 | Developer/Distribuidor con min licencias | ✅ B2B revenue |
| 8 | 12+ | App ad-free + plugins + webhooks + obs | ✅ Múltiples streams |

---

## Otras vías de monetización (req. 11)

1. **Data licensing histórica B2B** — dumps CSV/Parquet (5/10/20 años) a fintechs, casas de cambio, investigadores. Pricing por país/años. Entrega vía link directo desde el VPS o, si llega volumen, evaluar Cloudflare R2 (free tier permanente).
2. **Widgets white-label embebibles** — `<script src="cdn.api.tld/widget.js" data-key="...">` personalizable. Cobro mensual por dominio.
3. **Bot Telegram/WhatsApp/Discord premium** — alertas, conversiones, comparativas. Freemium: 5 alertas gratis, ilimitado USD 2.99/mes.
4. **Afiliación a remesadoras y exchanges** — comparativa "mejor tasa para enviar USD→VES hoy" con links afiliados (Reserve, Zinli, Binance P2P, Wise, Western Union). Comisión por conversión.
5. **API de conversión enriquecida** — `POST /v1/convert` con fees de remesadoras, predicción ML (ARIMA simple), recomendación de timing. Endpoint pago.
6. **Reportes B2B mensuales en PDF** — análisis de volatilidad por país, comparativas, tendencias. USD 49/mes para contadores, importadores, ecommerce.
7. **Marketplace de proveedores comunitarios** — terceros publican scrapers que cumplen el trait, reciben revenue share del consumo.
8. **Tier Enterprise** — USD 499+/mes con IP whitelisting, soporte 24/7, SLA 99.95%, on-premise opcional.
9. **Conectores contables** — Profit Plus, SAP B1, Odoo, QuickBooks. Cobro por instalación + mantenimiento anual.
10. **Sponsorship de fuentes** — exchanges/casas de cambio pagan por destacarse en comparativas (con disclosure).

---

## Stack Rust recomendado

| Necesidad | Crate |
|---|---|
| Web framework | `axum 0.8` (migración en Fase 1 Tarea 0 — ver [ADR 0005](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/decisions/0005-framework-axum.md)) |
| HTTP middleware | `tower 0.5` + `tower-http 0.6` (TraceLayer, CORS, RequestId, Compression, Timeout) |
| Reverse proxy / LB | Traefik v3 (TLS Let's Encrypt auto, Docker provider, métricas Prometheus nativas) — ver [ADR 0008](decisions/0008-infrastructure.md) |
| Hosting | Contabo Cloud VPS 20 + Cloudflare (registrar + DNS + R2 ready) — single VPS, 2+ replicas API |
| Container registry | Docker Hub (publish en cada Release); GHCR solo opt-in — repos privados pagan el storage de GitHub Packages ([ADR 0014](decisions/0014-container-registry-docker-hub.md)) |
| Zero-downtime deploys | `docker-rollout` (CLI OSS para compose) |
| DB | `sqlx 0.8` con `postgres`, `runtime-tokio-rustls`, `macros`, `migrate`, `rust_decimal` |
| Cache | `redis 0.27` con `tokio-comp`, `connection-manager` |
| Scheduler | `tokio-cron-scheduler` |
| Scraping | `reqwest 0.12` + `scraper` (ya en uso) |
| Decimal | `rust_decimal` + `rust_decimal_macros` |
| Auth | `jsonwebtoken`, `argon2`, `uuid` |
| Importer | `csv`, `tokio::io::AsyncBufReadExt` para streaming |
| Webhooks | `reqwest` + `hmac` + `sha2` |
| Observability | `tracing`, `tracing-subscriber`, `opentelemetry`, `axum-prometheus`, `tower-http::trace` |
| Docs OpenAPI | `utoipa` + `utoipa-axum` + `utoipa-swagger-ui` (Swagger UI en `/docs`) |
| RSQL filtering | `rsql-rs` (parsear `?filter=...` a `sqlx::QueryBuilder`) |
| Bot Telegram | `teloxide` |
| Email | `lettre` |
| Pagos | `stripe-rust` + cliente custom MercadoPago |

---

## Riesgos y preguntas abiertas

1. **Legalidad del scraping** — revisar TOS de BCV y demás bancos centrales. Tener fallback manual si bloquean IP.
2. **Pagos en VE** — Stripe no opera en VE. Decidir entre MercadoPago, Stripe vía LLC USA, BinancePay, criptos, Reserve. Define la entidad legal.
3. **Pricing concreto** — propuesta inicial: Free 1k req/mes, Pro USD 15/mes ilimitado fair-use, Developer USD 99/mes con 50 subkeys.
4. **Modelo plugins** — Shopify cobra 20% revenue share, PrestaShop addons one-time. ¿Subscription o pago único + mantenimiento?
5. **Decimal precision** — ¿4, 8 o 12 decimales por moneda? Cripto requiere más; fiat 4-6 basta.
6. **Multi-tenant DB** — ¿single DB compartida o schema por cliente Enterprise? Decidir antes de Fase 4.
7. **Backups/retención** — política GDPR-friendly aunque VE no aplique (clientes EU futuros).
8. **Mobile** — Flutter (time-to-market) vs nativo (widget homescreen rico) vs Tauri Mobile.
9. **Mantenimiento de plugins PHP/JS** — repos en stack distinto. ¿Outsource o aprender?
10. **Costos infra** — Hetzner/Contabo (~USD 20-40/mes) vs cloud managed (USD 200+).
11. ~~**Licencia OSS** — el repo tiene Apache 2.0. Si se monetiza, considerar BUSL o split (core OSS, cloud propietario).~~ **RESUELTO 2026-07-20:** relicenciado a **BUSL-1.1** (Change License Apache-2.0, Change Date a 4 años, Additional Use Grant no-competitivo). Ver [ADR 0012](decisions/0012-license-busl.md).

---

## Archivos críticos a modificar (Fase 1)

- `src/main.rs` — **Tarea 0:** rewrite a Axum (`tokio::main`, `Router`, `axum::serve`); luego: registrar pool DB, Redis, scheduler, layers auth, registry de proveedores.
- `src/scrapers/ve/bcv_scraper.rs` — refactor a `src/providers/ve/bcv.rs` implementando trait.
- `src/models.rs` — `f64` → `Decimal`; separar dominio (`RawRate`) de DTO (`RateResponse`); derivar `IntoResponse` o usar `Json<T>` wrappers.
- `src/app_state.rs` — añadir `PgPool`, `RedisConn`, `ProviderRegistry`; `Clone` requerido por `with_state`.
- `src/v1/ve/bcv/mod.rs` — handlers reescritos como funciones Axum con extractors; leen DB/cache primero.
- `src/v1/ve/sources.rs` — generalizar a `src/v1/sources.rs` (multi-país) y migrar a Axum.
- `src/error.rs` — nuevo: `AppError` + `IntoResponse` impl con problem+json.
- `Cargo.toml` — **remover** `actix-web`, `actix-cors`; **agregar** `axum`, `tower`, `tower-http`, `sqlx`, `redis`, `tokio-cron-scheduler`, `rust_decimal`, `utoipa`, `utoipa-axum`, `utoipa-swagger-ui`.
- `docker-compose.yaml` — añadir `postgres:16` y `redis:7` con healthchecks.
- Crear `migrations/` (sqlx CLI).
- Crear `.env.example` con variables nuevas.

---

## Verificación end-to-end por fase

| Fase | Cómo verificar |
|---|---|
| **1** | `docker compose up` → `curl /v1/ve/bcv/usd` devuelve `previous_rate`, `status`, `percent_difference` reales. Tests `cargo test --features integration`. |
| **2** | Insertar provider con cron `0 16 * * THU`, esperar disparo; CSV de 1825 filas (5 años) importa < 5 min; `/history?from=...&to=...` devuelve serie. |
| **3** | Crear usuario Free → 1001 requests → 429; checkout MercadoPago sandbox crea subscription Pro; `/v1/ar/bcra/usd` devuelve tasa real. |
| **4** | Developer crea 10 subkeys con scope `["VE","CO"]`, una intenta `/v1/ar/...` → 403; revocar key → siguiente request → 401 en < 1s. |
| **5** | Lighthouse mobile > 90; instalar app en device físico, recibir notificación push de alerta. |
| **6** | `k6 run load.js` → p95 < 50ms en endpoint cacheado a 5k rps; Grafana muestra métricas; `/docs` muestra Swagger UI completo. |
