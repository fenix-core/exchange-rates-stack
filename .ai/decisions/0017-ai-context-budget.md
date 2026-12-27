# ADR 0017 — Presupuesto de contexto para la IA

- **Estado:** Aceptado
- **Fecha:** 2026-12-27
- **Origen:** ADR 0040 de OptiBienestar 360, adaptado

## Contexto

Las herramientas de IA cargan el brief del repo en cada sesión. En la API ese brief pesaba 7,5 KB, el de `.ai/` otros 10 KB, y las mismas decisiones estaban copiadas en tres archivos. Al vencerse, la IA seguía la copia vieja: los playbooks pedían usar `utoipa` y `.sqlx/`, que el código no tiene.

## Decisión

1. **`AGENTS.md` es el brief de cada repo**, porque lo leen varias herramientas. `CLAUDE.md` solo lo importa con `@AGENTS.md`. Tope: 6 KB y 100 líneas, con reglas duras y una tabla de qué leer según la tarea.
2. **`.ai/CLAUDE.md`, si existe, hasta 3,5 KB:** solo describe la carpeta.
3. **Los ADR se listan en `decisions/README.md`**, no en los briefs.
4. **Reglas por ruta en `.claude/rules/`**, siempre con `paths:`. El brief las enlaza para que las encuentren las demás herramientas.
5. **Playbooks frecuentes como skills** en `.claude/skills/`: descripción de hasta 400 caracteres y un cuerpo corto que remite al playbook.
6. **Sin datos que se vencen** en los briefs: ni conteos ni versiones que ya declara un archivo del repo.
7. **Los secretos y los archivos generados** se bloquean con `permissions.deny` en `.claude/settings.json`.
8. **`.ai/tools/audit.py` lo verifica** en todos los repos, junto con los enlaces. Correrlo al tocar docs.

## Alternativas descartadas

- **Un brief por herramienta:** se desincronizan.
- **Solo `CLAUDE.md`:** otras herramientas no lo leen.

## Consecuencias

- Cada sesión arranca con menos contexto y lee lo demás cuando la tarea lo pide.
- Al agregar una regla hay que decidir dónde va: brief, regla por ruta, spec o playbook.
- El bloqueo de lectura es una ayuda contra descuidos, no un control de seguridad.
