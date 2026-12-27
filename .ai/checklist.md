# Checklist operacional del roadmap

> **Propósito:** vista táctica del [ROADMAP](ROADMAP.md). Subtareas atómicas, taggeadas con **prioridad + complejidad**, para elegir qué hacer según el tiempo/contexto disponible.
>
> **No reemplaza el ROADMAP** — el roadmap explica el "por qué" y el "cuándo" estratégico; este checklist es el "qué hago hoy".
>
> **Mantener actualizado:** marcar `- [x]` con fecha al completar. Después, recalcular los totales con `python3 .ai/tools/totals.py`.
>
> **Referencias:** un `#N` sin repo es un PR de `exchange-rates-api`, donde vivía este plan hasta el 2026-12-27; las rutas `src/` y `migrations/` también son de ese repo.
>
> **Vista alternativa por dominio:** [`checklist-vertical.md`](checklist-vertical.md) agrupa las mismas tareas por área funcional (persistencia, auth, billing, clientes, etc.).

## Cómo leer las etiquetas

Cada subtarea lleva `[P/C]` donde:

### Prioridad (P)

| Tag | Significado | Usar cuando… |
|---|---|---|
| **P0** | Blocker / crítico | El resto de la fase depende de esto |
| **P1** | Alta | Genera revenue, desbloquea múltiples tareas, o resuelve riesgo grande |
| **P2** | Estándar | Trabajo normal del roadmap |
| **P3** | Nice-to-have / wishlist | Mejora pero no urgente |

### Complejidad (C)

| Tag | Esfuerzo aprox. | Ejemplo |
|---|---|---|
| **C1** | < 30 min | Config change, single line edit, agregar dep |
| **C2** | 30 min - 2 h | Un módulo, patrón conocido, sin research |
| **C3** | 2 h - 1 día | Multi-archivo, algo de investigación |
| **C4** | 1-3 días | Cross-cutting, varios subsistemas |
| **C5** | 3+ días | Arquitectural, decisiones/research importante |

### Criterios para elegir tarea

- **Poco tiempo (30min - 2h):** filtrá visualmente por `C1` o `C2`. Hay muchos en cada fase.
- **Cliente quiere feature X:** buscá tareas con `P1`/`P0` en la fase correspondiente.
- **Sesión productiva larga (4+ horas):** atacá `C3`/`C4`. Si vas a hacer `C5`, plan mode obligatorio.
- **Sin prioridad externa:** ir top-down por orden del archivo (sigue secuencia del roadmap).

---

## Resumen ejecutivo

| Fase | Foco | Archivo | Tareas | Hechas | Pendientes | % | Estimado | Estado |
|---|---|---|---|---|---|---|---|---|
| **1** | API libre funcional | [`fase-1-free-functional-api`](checklists/fase-1-free-functional-api.md) | 98 | 95 | 3 | 97% | 8-12 semanas | 🟡 En progreso |
| **2** | Web frontend + ads | [`fase-2-web-frontend-ads`](checklists/fase-2-web-frontend-ads.md) | 22 | 10 | 12 | 45% | 4-6 semanas | 🟡 En progreso |
| **3** | Mobile app + ads | [`fase-3-mobile-app-ads`](checklists/fase-3-mobile-app-ads.md) | 15 | 1 | 14 | 7% | 4-6 semanas | 🟡 En progreso |
| **4** | Auth + límites | [`fase-4-auth-limites`](checklists/fase-4-auth-limites.md) | 17 | 15 | 2 | 88% | 4-6 semanas | 🟡 En progreso |
| **5** | Plan Pro flat | [`fase-5-plan-pro-flat`](checklists/fase-5-plan-pro-flat.md) | 11 | 0 | 11 | 0% | 2-4 semanas | 🔲 Por iniciar |
| **6** | Descuentos por ciclo | [`fase-6-descuentos-ciclo`](checklists/fase-6-descuentos-ciclo.md) | 7 | 0 | 7 | 0% | 1-2 semanas | 🔲 Por iniciar |
| **7** | Tarifa Developer | [`fase-7-tarifa-developer`](checklists/fase-7-tarifa-developer.md) | 10 | 0 | 10 | 0% | 3-4 semanas | 🔲 Por iniciar |
| **8** | Ad-free + plugins + obs | [`fase-8-adfree-plugins-obs`](checklists/fase-8-adfree-plugins-obs.md) | 24 | 7 | 17 | 29% | 6-8 semanas | 🟡 En progreso |
| **Trans.** | CI/CD, Deploy, Doc, Compliance, Wishlist | [`cross-cutting`](checklists/cross-cutting.md) | 37 | 10 | 27 | 27% | continuo | 🟡 En progreso |
| **TOTAL** | | | **241** | **138** | **103** | **57%** | **32-48 semanas** | **🟡 En progreso** |

> Estimados asumen ~20 hrs/semana de dev. Pueden bajar 30-50% con dedicación full-time, o subir 50-100% con interrupciones frecuentes.

---

## Notas operativas

### Cómo trabajar este checklist

1. **Antes de cada sesión** decidir criterio: tiempo disponible, prioridad de negocio, fase actual.
2. **Filtrar mentalmente** por tags `[P/C]` según el criterio.
3. **Marcar `- [x]` con fecha** al completar (ej. `- [x] [P0/C1] foo — 2026-05-15`).
4. **Si descubrís subtareas adicionales** mientras trabajás, agregalas aquí en lugar de hacerlo silenciosamente.
5. **No marcar prematuramente** — solo cuando esté tested + committed.

### Mantener sincronizado con realidad

- Si una tarea cambia de scope drásticamente → editar la descripción en su archivo de fase.
- Si se agrega una fase → agregar archivo nuevo en `checklists/` + fila en la tabla + sección en el ROADMAP.
- Si se renumeran fases → buscar/reemplazar consistente.
- Si un tag de prioridad/complejidad estaba mal estimado → corregirlo después de hacer la tarea (con la lección aprendida).

### Sugerencia: revisar cada 2 semanas

Cada 2 semanas hacer un sweep: ¿qué se completó? ¿qué se postergó? ¿hay nuevas prioridades del negocio? Actualizar la tabla de resumen al inicio.

## Referencias

- [`ROADMAP.md`](ROADMAP.md) — visión estratégica.
- [`checklist-vertical.md`](checklist-vertical.md) — vista por dominio (alternativa a esta vista por fase).
- [`context/current-state.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/context/current-state.md) — qué existe HOY en el código de la API. Los demás repos tienen el suyo; el despliegue está en [`context/current-state.md`](context/current-state.md).
- [`context/financial-projections.md`](context/financial-projections.md) — números para decidir prioridad por revenue.
- [`playbooks/`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai/playbooks) — checklists por tipo de tarea (new-provider, new-endpoint, new-migration).
