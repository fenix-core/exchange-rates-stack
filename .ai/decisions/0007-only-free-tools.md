# ADR 0007 — Política: solo herramientas libres / sin trials

- **Status:** Aceptado
- **Fecha:** 2026-05-02

## Contexto

Necesitamos uniformidad en la elección de herramientas, dependencias y servicios externos. Para mantener autonomía financiera y evitar lock-in con SaaS de terceros, todas las decisiones tecnológicas deben evaluarse contra criterios estrictos de costo y disponibilidad.

## Decisión

**Toda herramienta, librería o servicio externo usado en este proyecto DEBE cumplir alguna de estas categorías:**

1. **Software libre / open source self-hosted.** Sin restricciones de uso, sin necesidad de pago para funciones core. Ej: PostgreSQL, Redis, Grafana, Prometheus, Tempo, Loki, MinIO.
2. **Servicios con free tier permanente y sin trial.** El plan gratuito **no expira ni degrada** según uso esperado del proyecto en sus primeros 12-24 meses. Ej: Cloudflare (free tier permanente para nuestro uso), GitHub Actions (free tier amplio para repos públicos y privados).
3. **Procesadores de pago transaccionales.** Sin suscripción ni cuota fija; cobran un porcentaje **solo sobre transacciones recibidas**. Ej: Stripe, MercadoPago, BinancePay. Justificados porque son la única forma de cobrar a clientes externos y no implican costo si no hay ingresos.

**Quedan EXCLUIDOS:**
- ❌ Servicios con período de evaluación trial (Clerk Pro, Auth0 paid, Datadog, NewRelic, etc.).
- ❌ Servicios con free tier que se vuelven paid pasado un umbral de uso bajo (Sentry SaaS más allá del límite de eventos, Logtail, Better Uptime, Heroku).
- ❌ Bibliotecas con licenciamiento dual donde el uso comercial requiere pago (Redis Stack ciertos módulos, MongoDB SSPL para algunos casos, Elastic post-cambio de licencia).
- ❌ APIs/integraciones de terceros que requieren suscripción mensual fija (geo-IP services como MaxMind premium, etc.).

## Aplicación a herramientas existentes

| Herramienta | Estado | Por qué |
|---|---|---|
| **Rust + Axum + Tower** | ✅ Permitido | OSS Apache/MIT |
| **PostgreSQL 16** | ✅ Permitido | OSS PostgreSQL License |
| **Redis 7** | ✅ Permitido | OSS BSD (Redis 7.x sigue OSS; no usar features de Redis Stack que tengan SSPL) |
| **sqlx, redis-rs, tokio, etc.** | ✅ Permitido | Crates Rust OSS |
| **Docker + docker-compose** | ✅ Permitido | OSS (Docker Engine + Compose) |
| **Cloudflare** (DNS, WAF free tier, R2) | ✅ Permitido | Free tier permanente para nuestro volumen |
| **GitHub Actions** | ✅ Permitido | Free tier amplio (2000 min/mes priv, ilimitado público) |
| **Grafana / Loki / Tempo / Prometheus** | ✅ Permitido | OSS self-hosted |
| **Upptime** | ✅ Permitido | OSS via GitHub Actions |
| **Stripe** | ⚠️ Permitido condicional | Solo fees transaccionales (~2.9% + USD 0.30/cobro). No subscription. |
| **MercadoPago** | ⚠️ Permitido condicional | Idem Stripe. Necesario para LATAM/VE. |
| **BinancePay / criptos** | ⚠️ Permitido condicional | Idem. Útil para usuarios sin acceso a banca tradicional. |
| **AdSense / AdMob** | ⚠️ Permitido condicional | Free para publisher; comparten revenue. Sin costo si no hay ingresos. |
| **claude-mem** | ✅ Permitido | OSS (instalado vía npx) |
| **`npx skills add` registries** | ✅ Permitido | Skills OSS de GitHub |
| **Clerk** | ❌ Excluido | Free tier hasta 10k MAU, luego paid. Lock-in. **Reemplazo:** auth self-hosted ([spec 09](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/09-auth.md)). |
| **Auth0** | ❌ Excluido | Free tier limitado a 7k MAU activos, paid pasado eso. |
| **Sentry SaaS** | ❌ Excluido | Free tier 5k events/mes — se agota rápido en producción. **Reemplazo:** Sentry self-hosted (OSS), o `tracing` + Loki. |
| **Datadog / NewRelic / Logtail** | ❌ Excluido | Trial → paid. **Reemplazo:** stack OSS Grafana + Loki + Tempo + Prometheus. |
| **Vercel / Netlify** | ⚠️ Si usan | Free tier permanente para web frontend, OK si nos mantenemos dentro. Alternativa: deploy estático en Cloudflare Pages (también free). |
| **MongoDB Atlas** | ❌ N/A | No usamos Mongo, pero confirmar si surge — SSPL licensing puede ser problema. |

## Excepciones (proceso para incorporar paid services)

Si en el futuro un servicio paid es realmente necesario y no hay alternativa OSS viable, requiere:

1. **ADR nuevo** documentando: por qué es imprescindible, qué alternativas OSS se evaluaron y por qué no sirven, costo mensual estimado, plan de migración a OSS si el costo se vuelve prohibitivo.
2. **Aprobación explícita** del owner del proyecto.
3. **Métricas de costo** trackeadas mensualmente.

## Reglas operativas

1. **Antes de instalar dependencia/servicio nuevo:** verificar licencia y modelo de pricing.
2. **Ante duda:** consultar este ADR. Si no aparece la herramienta, default es OSS-only.
3. **Skills nuevas:** verificar que el SKILL.md no recomiende stack paid sin alternativa OSS.
4. **Documentación:** specs y roadmap NO deben mencionar herramientas excluidas como recomendación principal. Sí pueden mencionarlas como "alternativa rechazada" con justificación.
5. **Auditoría:** revisar `Cargo.toml`, `package.json` (cuando exista), `docker-compose.yaml` y skills instalados cada 3 meses contra esta política.

## Consecuencias

### Positivas
- **Cero costo recurrente** de software/servicios (solo infra: VPS, dominio, CDN).
- **Autonomía:** podemos migrar de proveedor sin re-arquitectura.
- **Privacidad:** datos de usuarios viven en infra que controlamos (relevante para LATAM/VE donde data residency US/EU puede ser sensitivo).
- **Sin lock-in:** decisiones reversibles.
- **Ahorro proyectado vs SaaS típico:** ~USD 200-500/mes evitados (Clerk + Sentry + Datadog + Vercel Pro + etc.).

### Negativas
- **Más trabajo de operaciones:** auto-hostear Grafana/Loki/Tempo/Prometheus requiere setup y mantenimiento (~1-2 días iniciales, ~horas/mes ongoing).
- **Time-to-market mayor:** auth self-hosted toma ~3 semanas vs 2-3 días con Clerk.
- **Risk de bugs propios** en código de auth, cache, etc., que un SaaS maduro ya resolvió.
- **Curva de aprendizaje:** devs nuevos necesitan entender el stack completo, no solo "usar Clerk".

Trade-off aceptado: priorizar control y costo cero sobre velocidad inicial.

## Referencias

- Stack tecnológico: [ADR 0001](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/decisions/0001-stack.md).
- Auth self-hosted: [spec 09-auth.md](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/09-auth.md).
- Observabilidad self-hosted: [spec 12-observability.md](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/12-observability.md).
- Skills instalados y filtrados por esta política: [`../skills.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/skills.md).
