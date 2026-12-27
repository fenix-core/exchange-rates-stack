---
name: new-adr
description: Redactar un ADR con número, formato e índice correctos. Usar cuando se decide o cambia algo de arquitectura, API, datos, infraestructura o convenciones.
---
# ADR nuevo

1. Revisar el [índice](../../../.ai/decisions/README.md). Si el tema ya tiene ADR, el nuevo lo enmienda o lo reemplaza.
2. Ubicarlo: hub si afecta a más de un repo; si no, el repo que corresponda. Portal y app de gestión tienen su propia numeración.
3. Escribirlo según [`.claude/rules/adr.md`](../../rules/adr.md), en `NNNN-kebab-en-ingles.md`.
4. Agregar la fila al índice y subir el próximo número libre.
5. Si genera trabajo, agregar las tareas al checklist de su fase y recalcular con `python3 .ai/tools/totals.py`. Una tarea nueva en la Fase 1, la 7 o la 8 puede pedir ajustar `VERTICALS` en ese script.
