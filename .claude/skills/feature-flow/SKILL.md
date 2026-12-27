---
name: feature-flow
description: Llevar una funcionalidad que cruza repos (decisión, API, clientes, despliegue, docs) en el orden correcto, con un PR por repo. Usar cuando una tarea toca más de un repo del ecosistema.
---
# Funcionalidad entre repos

No empezar un paso hasta que el anterior fije su contrato.

1. **Decidir** (hub): ¿ya hay ADR? Si cambia la API, los datos o una convención, escribir uno (skill `new-adr`).
2. **API:** migración, repositorio, endpoint y permiso. El contrato para los clientes es la spec REST de la API o el PR, no una suposición.
3. **Clientes:** portal, app de gestión y app móvil, según a quién afecte. Anotar la versión mínima de la API que necesitan.
4. **Despliegue** (este repo): variables, secretos y perfiles nuevos. La API se despliega antes que los clientes.
5. **Docs:** skill `docs-sync`.

- Las migraciones deben servir a la versión vieja y a la nueva a la vez: durante el rollout corren las dos.
- Un PR por repo, que cite a los demás. Decir en qué orden se mergean.
- Leer en cada repo su `AGENTS.md` antes de tocarlo.
