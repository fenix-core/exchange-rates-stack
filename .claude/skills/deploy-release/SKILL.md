---
name: deploy-release
description: Desplegar o actualizar la API, el portal o la app de gestión en el VPS, o volver a una versión anterior. Usar cuando se pida sacar un release, desplegar, actualizar un entorno o hacer rollback.
---
# Release y despliegue

Si el stack todavía no corre en el VPS, seguir antes [`vps-first-deployment.md`](../../../.ai/playbooks/vps-first-deployment.md).

1. **Imagen:** publicar el Release en GitHub en el repo del servicio; su workflow construye y sube la imagen a Docker Hub. Confirmar que el tag existe antes de seguir.
2. **Tag:** actualizar el valor por defecto en `deployment/env_template.env` y la tabla de variables y los ejemplos de `README.md` y `README.es.md`, en un PR de este repo.
3. **Servidor:** seguir la sección de despliegue del [`README.md`](../../../README.md): `./deploy.sh <servicio> <tag>`. Si la versión trae migraciones, con `--backup exchange-rates`.
4. **Volver atrás:** el mismo comando con el tag anterior. No deshace migraciones.
5. **Registrar:** actualizar releases y despliegue en [`.ai/context/current-state.md`](../../../.ai/context/current-state.md).

La API se despliega antes que sus clientes. Pedir confirmación antes de cada acción en el servidor: es compartido.
