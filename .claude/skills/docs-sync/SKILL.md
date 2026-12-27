---
name: docs-sync
description: Reflejar PR ya mergeados en los checklists, los totales y el estado actual del hub y de cada repo. Usar cuando se pida actualizar la documentación o marcar tareas hechas.
---
# Sincronizar docs con lo mergeado

1. En cada repo: `git fetch` y `gh pr list --state merged --limit 20 --json number,title,mergedAt`. No cambiar la rama del usuario; si hace falta otra, usar `git worktree`.
2. Buscar cada tarea con `grep -n` en `.ai/checklists/fase-*.md` y `cross-cutting.md`; los `vertical-*` solo enlazan. Marcarla `- [x]` con fecha y PR (`api#97`).
3. Marcar solo lo que el código confirma. Si una tarea quedó a medias, dejarla abierta y anotar qué falta.
4. `python3 .ai/tools/totals.py`.
5. Actualizar `context/current-state.md` del repo que cambió; el del hub, solo por releases o despliegues.
6. `python3 .ai/tools/audit.py`, y un PR de docs por repo.
