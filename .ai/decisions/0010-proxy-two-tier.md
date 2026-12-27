# ADR 0010 — Proxy en dos capas: nginx-proxy-manager al borde + Traefik per-stack

- **Status:** Aceptado
- **Fecha:** 2026-05-20
- **Supersede parcialmente:** [ADR 0008](0008-infrastructure.md) (sección "Traefik v3 como reverse proxy único del VPS")

## Contexto

[ADR 0008](0008-infrastructure.md) congeló Traefik v3 como reverse proxy único en el VPS Contabo, manejando TLS Let's Encrypt + routing de subdominios. Al momento de adquirir el VPS, sin embargo, la realidad fue otra:

- El VPS ya estaba en uso para **otros proyectos** (no solo `exchange-rates-api`) gestionados con **nginx-proxy-manager (NPM)**.
- NPM ya manejaba TLS (Let's Encrypt via ACME), subdominios y custom locations para todos esos servicios.
- Migrar los otros proyectos de NPM → Traefik tiene costo operacional alto y no agrega valor a esos proyectos individualmente.
- NPM tiene una limitación conocida con upstreams dinámicos: cuando un container se reemplaza (rollout, restart por fail), NPM no detecta automáticamente el nuevo upstream — requiere edición manual del proxy host o refresh tardío.

Para `exchange-rates-api` específicamente, vamos a tener **2+ réplicas** que se rotan durante deploys (docker-rollout) y eventuales restarts por fallo. Necesitamos un balanceador que descubra réplicas dinámicamente vía Docker labels.

## Decisión

Adoptar un **modelo de proxy en dos capas**:

### Capa 1 — `nginx-proxy-manager` al borde (existente)

- Vive en el VPS host network o en un compose dedicado a infra compartida.
- **TLS termination**: gestiona certificados Let's Encrypt para todos los subdominios del VPS (incluyendo `rates-api.jeaninformatico.com`).
- **Routing por subdominio**: un proxy host por servicio (uno apunta a Traefik del stack `exchange-rates-api`, otros a los demás proyectos directamente).
- **Custom locations, redirects, access lists**: para casos donde NPM ya cumple.

### Capa 2 — Traefik v3 dentro del stack `exchange-rates-api`

- Vive como servicio adicional dentro del `docker/docker-compose.yaml` del proyecto.
- **NO expuesto a host** — sin `ports:` al host, solo accesible vía la red Docker compartida.
- **Service discovery**: lee Docker labels via socket para descubrir las réplicas de `rest-api` y balancear entre ellas.
- **Healthchecks**: si una réplica falla, Traefik la saca del pool automáticamente.
- **Zero-downtime**: durante un `docker-rollout`, Traefik engancha la réplica nueva antes de soltar la vieja, sin que NPM se entere de los cambios.

### Red Docker compartida

Una red Docker **external** (`secure_proxy_network` o similar) une NPM con los Traefiks per-stack. Cada stack del VPS se une a esa red. NPM tiene los proxy hosts apuntando a `http://traefik-<stack>:80`.

```yaml
# en docker/docker-compose.yaml de exchange-rates-api
networks:
  exchange_network:
    name: "${EXCHANGE_NETWORK_NAME}"
    driver: bridge
  secure_proxy_network:
    name: "secure-proxy-network"
    external: true   # creada/gestionada por la stack de NPM
```

## Alternativas consideradas

### A) Traefik único al borde (ADR 0008 original)

**Rechazado.** Implica migrar todos los demás proyectos del VPS a Traefik, lo que el dueño no quiere asumir como costo operacional. Además requiere reconfigurar TLS para todos.

### B) Solo NPM, sin Traefik interno

**Rechazado.** NPM no maneja bien upstreams dinámicos. Cada `docker-rollout` requeriría edits manuales en la UI de NPM o usar su API para refrescar. Pierde la ventaja de zero-downtime real.

Alternativa más simple sería usar el DNS interno de Docker (compose service name) y dejar que NPM balancee a `rest-api:8181` (Docker DNS round-robin entre las réplicas). Funciona pero el DNS no se actualiza inmediatamente en swap; hay ventanas de 502 durante deploys.

### C) Reemplazar NPM por Caddy / otro proxy moderno

**Rechazado.** Cambiar el proxy al borde afecta todos los proyectos del VPS, fuera del scope de este ADR.

## Consecuencias

### Positivas

- NPM sigue funcionando para todos los servicios del VPS sin cambios.
- Traefik resuelve replica swap transparentemente vía labels Docker.
- Cada stack es autocontenido: su Traefik vive dentro de su `docker-compose.yaml`, no afecta a otros stacks.
- Recovery point en caso de migrar el VPS: el stack de la app se mueve completo, solo hay que reconfigurar NPM al borde.

### Negativas

- Una capa de proxy extra (NPM → Traefik → rest-api). Latencia adicional: **~1ms**, despreciable.
- Mantener consistente la red Docker `external` entre NPM y los Traefiks per-stack (proceso manual de `docker network create` una vez en el host).
- Dos lugares para depurar problemas de routing (NPM logs + Traefik dashboard).

## Implicaciones operacionales

- [`.ai/specs/14-infrastructure.md`](../specs/14-infrastructure.md) debe actualizarse para reflejar el modelo de 2 capas (Traefik ya no al borde, NPM con TLS, red compartida).
- El [`docker/docker-compose.yaml`](https://github.com/fenix-core/exchange-rates-api/blob/main/docker/docker-compose.yaml) actual ya tiene la red `secure_proxy_network` external comentada como TODO — corresponde activarla cuando se agregue el servicio Traefik.
- El playbook de deploy (cuando se escriba) debe documentar el procedimiento para crear/recrear la red compartida si se reprovisiona el VPS.

## Referencias

- ADR 0008 (superseded en sección Traefik-at-edge): [`0008-infrastructure.md`](0008-infrastructure.md)
- nginx-proxy-manager: https://nginxproxymanager.com/
- Traefik service discovery via Docker labels: https://doc.traefik.io/traefik/providers/docker/
