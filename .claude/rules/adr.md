---
paths:
  - ".ai/decisions/**"
---
# Al tocar ADR

- Un ADR aceptado no se reescribe. Para cambiarlo: ADR nuevo, y en el viejo solo una línea "Enmendado por" o "Reemplazado por".
- Hub y API comparten numeración. El próximo número libre está en [`README.md`](../../.ai/decisions/README.md): usarlo, actualizarlo y agregar la fila, en el mismo PR.
- Formato: `# ADR NNNN — Título`, estado, fecha, Contexto, Decisión, Alternativas descartadas, Consecuencias. En español.
- Si aplica a un solo repo, va en el `.ai/decisions/` de ese repo.
