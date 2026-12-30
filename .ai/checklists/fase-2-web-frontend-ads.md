# Fase 2 — Web frontend + ads (repo separado)

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

> Stack: **Nuxt 4 (SSR + SPA) + Nuxt UI + BFF Nitro** — [ADR 0001 del repo web](https://github.com/fenix-core/exchange-rates-web/blob/main/.ai/decisions/0001-nuxt-ssr.md). Repo [`fenix-core/exchange-rates-web`](https://github.com/fenix-core/exchange-rates-web). Hosting: VPS Contabo vía Docker (imagen en Docker Hub, ver [ADR 0014](../decisions/0014-container-registry-docker-hub.md)).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 26 | 20 | 6 | 77% | 🟡 En progreso |
<!-- resumen-totales:end -->

- [x] [P0/C2] Crear repo `exchange-rates-web` + estructura inicial — 2026-10-10: `fenix-core/exchange-rates-web` (privado, BUSL-1.1, hook `pre-push`), PR web #1.
- [x] [P0/C3] Decisión de stack (ADR en el repo nuevo) — 2026-10-10: **Nuxt 4 SSR + SPA**, descartados Next.js (segundo stack de frontend sin beneficio) y Leptos (ecosistema UI/ads/SEO inmaduro). ADR 0001 del repo web.
- [x] [P0/C3] Landing page con SEO básico (OG tags, sitemap, schema.org) — 2026-10-10: `/ve` SSR con `useSeoMeta`, canonical, JSON-LD `ExchangeRateSpecification`, `/sitemap.xml` y `/robots.txt` dinámicos. `/` redirige a `/ve` mientras haya un solo país.
- [x] [P0/C3] Dashboard de tasas (consume API pública) — 2026-10-10: tarjetas BCV / Binance P2P / Dólar Promedio + otras divisas BCV, refresco cada 5 min. El navegador consume vía BFF (`/api/rates/{country}/{provider}`, cache 60 s, solo pares del catálogo).
- [x] [P1/C3] Gráfico histórico — 2026-12-28: web#20 y web#21. SVG propio, sin librería, por día, semana o mes. Desde web#28 a web#30 (2026-12-29), hasta cuatro tasas de cualquier divisa, resumen plegable e información fija para copiar.
- [x] [P1/C3] Calculadora de conversión interactiva — 2026-10-10: expresiones mixtas (`100$ + 1000Bs` → `101 $ = 101.000,00 Bs`), `× ÷ ( )`, formatos `1.000,50` / `1,000.50`, tasa del dólar seleccionable, `Decimal` sin floats, 26 tests.
- [x] [P1/C3] Comparativa entre fuentes (BCV vs paralelo, BCV vs USDT) — 2026-10-10: tarjeta "Brecha cambiaria" (Binance P2P vs BCV, % y Bs por dólar).
- [ ] [P1/C2] Integración AdSense (necesita aprobación previa, ~1-2 semanas wait) — código listo 2026-10-10 (slots con altura reservada, `/ads.txt`, `/privacidad`); falta solicitar aprobación con el sitio publicado y cargar IDs en `.env`.
- [x] [P1/C3] Endpoint API: `GET /v1/public/widget/{country}/{provider}` (CDN-friendly, ETag) — 2026-10-09: `src/v1/widget.rs`, JSON compacto, `max-age=300` + `stale-while-revalidate=600` acotado a la próxima vigencia, `?currencies=`.
- [x] [P2/C2] Widget embebible `<iframe>` para terceros — 2026-10-09: `?format=html` sirve la tarjeta (tema claro/oscuro, es/en) desde la API; el snippet de copia vive en el web.
- [ ] [P2/C1] Snippet de copia del widget `<iframe>` en la web — el endpoint ya responde en producción (2026-12-28).
- [x] [P1/C3] Captcha anti-bots para monetización — 2026-10-10: Turnstile (recomendado) o reCAPTCHA v3, cookie sellada de 6 h; el SSR usa token interno. Evita que el BFF sea un espejo gratis de la API paga y protege AdSense de tráfico inválido. Se activa solo por `.env`.
- [x] [P1/C2] Publicación de imagen Docker en cada Release — 2026-10-10: `publish.yaml` del repo web, registry configurable con las variables `DOCKER_HUB_*` como los demás repos (default Docker Hub), tags `<release>-alpine` + `alpine`; PRs web #2 y #3.
- [x] [P0/C2] Deploy en VPS (Docker) + DNS subdomain — 2026-12-28: `tasas.jeaninformatico.com` (canónico) y `rates.jeaninformatico.com`, con la web `0.0.008`.
- [ ] [P2/C2] Analytics (Plausible self-hosted o Cloudflare Analytics built-in)

### Mejoras del portal antes de la app

Diseño de referencia: [mockup](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/design/mockup.html) y [specs de la app](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/specs/00-overview.md).

- [x] [P0/C2] Corregir `RateCard`: rotulaba "Vigente" una tasa con fecha futura — 2026-12-27: web#9.
- [x] [P1/C3] Tasas: vigente y próxima, conversión con ambas, etiqueta de mayor valor, ícono por moneda y negativos en rojo — 2026-12-27: web#9 y web#11, que agrega el buscador.
- [x] [P1/C3] Menú, barra inferior y página Diferencias — 2026-12-27: web#11, web#14 y web#15.
- [x] [P1/C3] Calculadora: moneda del total, copiar, tecla `=` y teclas que no producen expresiones inválidas — 2026-12-27: web#10 y web#12, que agrega el formato de los números y más monedas.
- [x] [P1/C3] Portal en español e inglés — 2026-12-27: web#13.
- [x] [P2/C2] Compartir tasas, diferencias y cálculos como texto — 2026-12-27: web#16. Falta probarlo desde un teléfono real con el sitio publicado.
- [ ] [P2/C2] Tasa personalizada ("Mi tasa")
- [ ] [P2/C2] Página `/ve/acerca-de-las-tasas` — sin bloqueos: la Gaceta 7.120 Extraordinario se leyó el 2026-12-29 y sus reglas están en el [spec 01 de la app](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/specs/01-domain-rules.md).
- [x] [P2/C3] Consultar un día, varios o un rango — 2026-12-28: web#19 y web#21, que agrega todas las tasas de un día y la variación. Falta probarlo con el captcha activado y en un teléfono real.
- [x] [P2/C2] Peso colombiano en Tasas y Calculadora — 2026-12-28: web#17. Dólar BCV ÷ TRM, por 1.000 COP.
- [ ] [P2/C2] Instalación de la web en el teléfono
