# Vertical 7 — Clientes Web + Mobile

> Vista por dominio. Los checkboxes canónicos viven en los archivos de fase enlazados.
> Índice: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 44 | 19 | 25 | 43% | 🟡 En progreso |
<!-- resumen-totales:end -->

> Cuenta: Fases 2 y 3 y sub-tarea 8.1.

## Alcance

Front-ends que consumen la API pública: web (Nuxt 4 SSR — repo separado [`exchange-rates-web`](https://github.com/fenix-core/exchange-rates-web)), mobile app (Flutter — repo separado [`exchange-rates-app`](https://github.com/fenix-core/exchange-rates-app), en pausa hasta validar la web), widgets embebibles en sitios de terceros vía `<iframe>` / `<script>`, monetización por ads en ambos (AdSense web, AdMob mobile), opción ad-free vía IAP.

Es la cara visible del producto para usuarios no-API (consumidores finales que quieren ver "cuánto es el dólar hoy" sin escribir código).

## Dependencias

- **Vertical 1 (Persistencia + Providers):** consume endpoints públicos `/v1/{country}/{provider}/{currency}` + `/history`.
- **Vertical 2 (Cache):** widgets embebibles dependen del endpoint `/v1/public/widget/...` CDN-friendly con ETag.
- **Vertical 4 (Billing + Suscripciones):** flag `ad_free` se sincroniza vía IAP receipt + flag en cuenta usuario.
- **(Stacks externos):** Nuxt 4 + Nuxt UI (decidido 2026-10-10 — ADR 0001 del repo web), Flutter (decisión congelada).

## Hitos (links a tareas canónicas)

- **[Web frontend + ads](fase-2-web-frontend-ads.md)** (Fase 2, repo separado) — landing SEO, dashboard, gráfico histórico, calculadora, comparativas, captcha anti-bots, AdSense, widget embebible, deploy Docker en VPS.
- **[Mobile app + ads](fase-3-mobile-app-ads.md)** (Fase 3, repo separado) — Flutter app con pantallas principal/histórico/calculadora, widgets home Android+iOS, AdMob, light/dark mode, Play Store + App Store.
- **[Sub-tarea 8.1 — App ad-free](fase-8-adfree-plugins-obs.md#sub-tarea-81--app-ad-free-mobile)** (Fase 8) — IAP Flutter + flag backend.
