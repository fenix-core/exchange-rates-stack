# ADR 0018 — Una sola propuesta de PR, sin título repetido

- **Estado:** Aceptado
- **Fecha:** 2026-12-27
- **Enmienda a:** [ADR 0011](0011-pr-and-branch-conventions.md)

## Contexto

El ADR 0011 pide a la IA al menos tres títulos y tres ramas para elegir, y repetir el título como primera línea del cuerpo. En la práctica se usa una sola propuesta, y GitHub ya muestra el título aparte.

## Decisión

1. La IA entrega **un título, el cuerpo y una rama**, en ese orden, listos para copiar.
2. Título: `<tipo>: <Descripción imperativa>`, hasta 72 caracteres.
3. El cuerpo empieza en `## Summary` y sigue con `## Changes` y `## Test plan`.
4. El primer commit de una rama usa el título como asunto y el cuerpo del PR como mensaje.
5. Sin `Co-Authored-By` ni menciones a herramientas de IA.

El resto del ADR 0011 sigue vigente: tipos de rama, `--no-track` y nunca directo a `main`.

## Consecuencias

- Con un solo commit, el squash conserva el contexto sin reescribir nada.
