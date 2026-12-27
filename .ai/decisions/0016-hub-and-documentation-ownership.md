# ADR 0016 — El plan vive en el hub y cada repo es dueño de su documentación

- **Estado:** Aceptado
- **Fecha:** 2026-12-27

## Contexto

El plan, los ADR comunes y la documentación técnica de la API vivían juntos en `exchange-rates-api/.ai/`. Con cinco repos (API, portal, app de gestión, app móvil y despliegue), los demás dependían del repo de la API para saber qué construir y qué reglas seguir.

## Decisión

`exchange-rates-stack` es el **hub** del ecosistema, igual que `centro-optico-vicente` lo es de OptiBienestar.

| Contenido | Dónde |
|---|---|
| Roadmap, checklists de todas las fases, negocio, glosario, estado global e infraestructura | Hub |
| ADR que aplican a más de un repo | Hub |
| Specs, ADR, playbooks y estado del código propios | Cada repo, en su `.ai/` |

- **Una sola fuente:** los demás repos enlazan al hub; no copian.
- **Numeración:** los ADR movidos conservan su número, porque el código y los docs ya los citan. Hub y API comparten una secuencia: el siguiente ADR de cualquiera de los dos toma el próximo número libre del [índice](README.md). Los demás repos tienen su propia secuencia y se citan con el nombre del repo.
- **Checklists:** se marcan en el hub, en un PR posterior al merge del código. Los totales los recalcula `.ai/tools/totals.py`.

## Alternativas descartadas

- **Repo nuevo solo para documentación:** un repo más que mantener, sin ventaja sobre el de despliegue, que ya conoce a todos los servicios.
- **Checklists repartidos por repo:** evita el segundo PR, pero el avance global deja de verse en un solo lugar.

## Consecuencias

- Cerrar una tarea pide un PR en su repo y otro en el hub.
- Los enlaces entre repos son URL de GitHub: mover un archivo exige buscar sus referencias en los demás.
