# Fase 3 — Mobile app + ads (repo separado)

> Canonical de tareas de esta fase. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

> Stack: Flutter. Repo [`exchange-rates-app`](https://github.com/fenix-core/exchange-rates-app). **En pausa:** la web (Fase 2) va primero y la app traslada lo validado ahí ([ADR 0006 de la app](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/decisions/0006-web-first.md)). Alcance, orden y condiciones de cada entrega: [spec 12 de la app](https://github.com/fenix-core/exchange-rates-app/blob/main/.ai/specs/12-delivery-plan.md); aquí solo se marca el avance.

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 15 | 2 | 13 | 13% | 🟡 En progreso |
<!-- resumen-totales:end -->

- [x] [P0/C2] Crear repo `exchange-rates-app` — 2026-12-27 (app#1). El proyecto Flutter se crea en F1.
- [x] [P0/C3] F0 — Specs, ADR y mockup aprobados — 2026-12-29: Edwin, tras alinearlos con la web (app#5 a app#7). Quedan por decidir el historial gratis y la MMV en la consulta por fecha.
- [ ] [P0/C4] F1 — Tasas: vigente y próxima, mayor valor (MMV), favoritas, conversión, copiar, sin conexión, tema claro y oscuro
- [ ] [P0/C2] F2 — Diferencias entre tasas y barra inferior
- [ ] [P0/C4] F3 — Calculadora mixta, compartir y tasa personalizada. Cierra el MVP
- [ ] [P0/C3] Compilación en CI: APK, AAB e IPA
- [ ] [P2/C2] APK directo del MVP a un grupo de confianza (sin tiendas)
- [ ] [P0/C3] F4 — Publicar en Play Store: cuenta, declaraciones y prueba cerrada de 14 días
- [ ] [P0/C4] F5.1 — Historial, consulta por fecha, promedio, peso colombiano y barra personalizable
- [ ] [P0/C3] F5.1 — Publicar en App Store
- [ ] [P2/C4] F5.2 — Lector de precios con la cámara
- [ ] [P1/C3] F6 — Un banner de AdMob, sin intersticiales, y compra "Sin anuncios"
- [ ] [P1/C5] F7 — Premium: alertas, historial completo, exportar y widget. Necesita un servidor de alertas en la API
- [ ] [P2/C3] F8 — Datos de Pago Móvil, solo en el teléfono
- [ ] [P2/C4] F9 — Precios por banco. La API debe obtenerlos antes
