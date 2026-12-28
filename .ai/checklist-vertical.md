# Checklist por verticales (dominios funcionales)

> **Vista organizativa por dominio.** Útil para planificar releases temáticos, identificar dependencias entre módulos y decidir assignments.
>
> **Vista cronológica por fase:** [`checklist.md`](checklist.md). Los checkboxes canónicos viven en `checklists/fase-N-*.md` y `checklists/cross-cutting.md`. Los archivos de vertical son índices de alto nivel con links a los hitos correspondientes.

## Dependencias entre verticales

```
1 (Persistencia + Providers) ────► 2 (Cache + Scheduler + Importer)
                                ├─► 3 (Auth + Quotas)
                                └─► todos los demás (datos requeridos)

2 (Cache + Scheduler)        ────► 6 (Webhooks + Alertas)
                                └─► 7 (Clientes Web + Mobile)

3 (Auth + Quotas)            ────► 4 (Billing + Suscripciones)

4 (Billing + Suscripciones)  ────► 5 (Plugins + Distribuciones)
                                └─► 7 (Clientes pagados, IAP ad-free)

5 (Plugins + Distribuciones) ────► (Plugins externos consumen webhooks)

6 (Webhooks + Alertas)       ────► 8 (Observabilidad — emite métricas de delivery)

todos ───────────────────────────► 8 (Observabilidad + Ops)
```

## Tabla de verticales

| # | Vertical | Archivo | Fases impactadas | Tareas | Hechas | Pendientes | % | Estado |
|---|---|---|---|---|---|---|---|---|
| 1 | Persistencia + Providers | [`vertical-1-persistencia-y-providers`](checklists/vertical-1-persistencia-y-providers.md) | 1 | 57 | 55 | 2 | 96% | 🟡 En progreso |
| 2 | Cache + Scheduler + Importer | [`vertical-2-cache-scheduler-importer`](checklists/vertical-2-cache-scheduler-importer.md) | 1 + transversal | 48 | 37 | 11 | 77% | 🟡 En progreso |
| 3 | Auth + Quotas | [`vertical-3-auth-y-quotas`](checklists/vertical-3-auth-y-quotas.md) | 4 | 17 | 15 | 2 | 88% | 🟡 En progreso |
| 4 | Billing + Suscripciones | [`vertical-4-billing-y-suscripciones`](checklists/vertical-4-billing-y-suscripciones.md) | 5, 6 | 18 | 0 | 18 | 0% | 🔲 Por iniciar |
| 5 | Plugins + Distribuciones | [`vertical-5-plugins-y-distribuciones`](checklists/vertical-5-plugins-y-distribuciones.md) | 7, 8 | 14 | 0 | 14 | 0% | 🔲 Por iniciar |
| 6 | Webhooks + Alertas | [`vertical-6-webhooks-y-alertas`](checklists/vertical-6-webhooks-y-alertas.md) | 1, 8 | 12 | 8 | 4 | 67% | 🟡 En progreso |
| 7 | Clientes Web + Mobile | [`vertical-7-clientes-web-mobile`](checklists/vertical-7-clientes-web-mobile.md) | 2, 3, 8 | 43 | 17 | 26 | 40% | 🟡 En progreso |
| 8 | Observabilidad + Ops | [`vertical-8-observabilidad-y-ops`](checklists/vertical-8-observabilidad-y-ops.md) | 8 + transversal | 35 | 12 | 23 | 34% | 🟡 En progreso |

> Cada tarea canónica cuenta en un solo vertical: la suma (244) coincide con [`checklist.md`](checklist.md). Qué cuenta cada uno está al inicio de su archivo.

## Cómo usar esta vista

- **Para planificar un release temático** ("vamos a sacar todo lo de auth en una versión"), abre el vertical 3 y verás los hitos + sus links a tareas canónicas.
- **Para asignar trabajo a alguien que conoce un stack específico** ("este dev hace Flutter") → vertical 7 lista todas las tareas relacionadas al cliente mobile, indistinto de la fase del roadmap.
- **Para identificar bloqueos** → la sección "Dependencias" de cada vertical indica qué otros verticales tienen que estar terminados primero.
- **Para ver progreso real** → click sobre un hito y vas al archivo de fase donde viven los checkboxes con estado.

## Referencias

- [`checklist.md`](checklist.md) — vista cronológica/fase.
- [`ROADMAP.md`](ROADMAP.md) — visión estratégica.
- [`context/current-state.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/context/current-state.md) — qué existe en código HOY.
