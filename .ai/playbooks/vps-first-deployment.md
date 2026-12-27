# Primer despliegue del stack en el VPS

Reemplaza la API `0.0.013`, que hoy corre sola y sin base de datos, por este stack completo: API con persistencia, portal, app de gestión y backups. Para las actualizaciones siguientes basta `./deploy.sh` ([README](../../README.md)).

**Ensayado en local el 2026-12-27** con API `0.0.025`, web `0.0.006`, frontend `0.0.004` y Postgres 15.20: el corte duró 18 s y la vuelta atrás tuvo éxito. **No probado:** el VPS real, nginx-proxy-manager (NPM), Cloudflare ni `backup-stack`.

El servidor es compartido: quien ejecuta confirma cada paso marcado con ⚠️. Los pasos 1 a 5 no afectan a la API que está en línea.

## 1. Inventario (solo lectura)

```bash
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}'
docker ps -a --filter label=com.docker.compose.project=exchange-rates \
  --format '{{.Names}} → {{.Label "com.docker.compose.project.working_dir"}}'
docker network ls | grep -E 'database-stack|secure-reverse-proxy'
docker exec database-stack_postgres-db psql -U postgres -Atc 'show server_version' -c '\l'
docker compose version && df -h / && free -m
```

Anotar:

- La carpeta del compose viejo (`OLD`) y cómo se llama su proyecto. Esta guía supone `exchange-rates`.
- Los nombres de las dos redes. Si son otros, cambiarlos en el paso 3.
- Si hay un Postgres propio del stack viejo (`exchange-rates_postgres-db`) con datos. **Si los tiene, parar:** esta guía empieza con una base vacía.
- A dónde apunta hoy el proxy host `rates-api.jeaninformatico.com` en NPM: hace falta para volver atrás.

## 2. Código y herramientas

```bash
git clone https://github.com/fenix-core/exchange-rates-stack.git /opt/Development/exchange-rates-stack   # ajustar la ruta
cd /opt/Development/exchange-rates-stack/deployment
```

Instalar el plugin `docker-rollout`: comandos en el [README](../../README.md), sección de deploy sin downtime.

## 3. Configuración y secretos

`overwrite.env`:

```bash
EXTERNAL_DB_NETWORK_ENABLED=true
EXTERNAL_DB_NETWORK="database-stack_network"
EXTERNAL_PROXY_NETWORK_ENABLED=true
EXTERNAL_PROXY_NETWORK="secure-reverse-proxy_network"
REST_API_DB_HOST="database-stack_postgres-db"
REST_API_CACHE_IS_EXTERNAL="Y"
REST_API_CACHE_HOST="database-stack_redis-cache"
REST_API_APP_MODE="persistent"
REST_API_TRUSTED_PROXY_HOPS=3
WEB_SITE_URL="https://<subdominio-del-portal>"
```

**`REST_API_TRUSTED_PROXY_HOPS=3`:** el dominio pasa por Cloudflare, NPM y Traefik. Con `2`, la API toma la IP de Cloudflare y muchos visitantes comparten el mismo límite de intentos de login. Usar `2` solo si el registro DNS no pasa por Cloudflare (nube gris). Los tres subdominios deben estar igual. Con `3`, además, conviene que el firewall acepte 80/443 solo desde Cloudflare: quien llegue directo al servidor puede falsificar su IP.

```bash
./generate-env.sh
./generate_secrets.sh
./generate_random_secrets.sh            # "a" = todos
nano secrets/redis_password.txt         # la clave del Redis de database-stack, sin salto de línea al final
grep -l changeme secrets/*              # solo deben quedar banxico y captcha, que son opcionales
```

Guardar una copia de `secrets/` en el gestor de contraseñas.

## 4. ⚠️ Base de datos

Crea una base y cuatro roles nuevos en el Postgres compartido; no toca las demás bases.

```bash
./scripts/create-external-db-roles.sh
```

## 5. Ensayo en paralelo

Levanta el stack con otro nombre y otros puertos, contra la base definitiva. Aplica las migraciones y empieza a guardar tasas mientras la API vieja sigue atendiendo.

```bash
(
  export COMPOSE_PROJECT_NAME=exchange-rates-next REST_API_EXTERNAL_PORT=18281 \
         WEB_EXTERNAL_PORT=18280 FRONTEND_EXTERNAL_PORT=18282
  docker compose --profile all --profile admin up -d --wait
  sleep 10      # Traefik tarda unos segundos en ver las réplicas; antes responde 404
  for path in 18281/health/ready 18281/v1/ve/bcv/usd 18281/v1/ve/bcv/usd/history \
              18281/v1/public/widget/ve/bcv 18280/ve 18282/health; do
    curl -s -m 20 -o /dev/null -w "%{http_code} $path\n" "http://127.0.0.1:$path"
  done
)
```

Los seis deben dar **200**. Si alguno falla, ver los logs (`docker logs exchange-rates-next-rest-api-1`) y no seguir. Después, retirar el ensayo; la base queda lista:

```bash
( export COMPOSE_PROJECT_NAME=exchange-rates-next; docker compose --profile all --profile admin down )
```

## 6. ⚠️ Corte

La API queda fuera de línea desde el `down` hasta que NPM apunte al destino nuevo. Tener el panel de NPM abierto en el proxy host de la API.

El stack viejo y el nuevo usan el mismo nombre de proyecto y el mismo puerto. Sin apagar antes el viejo, el nuevo falla con `port is already allocated`.

```bash
(cd "$OLD" && docker compose down)      # sin -v: conserva los volúmenes
docker compose --profile all --profile admin up -d --wait
curl -i http://127.0.0.1:8181/health/ready
```

En NPM, con `http` y puerto como se indica:

| Dominio | Destino | Nota |
|---|---|---|
| `rates-api.jeaninformatico.com` | `exchange-rates_traefik:8181` | Editar el que existe |
| Subdominio del portal | `exchange-rates_traefik:3000` | Crear DNS y certificado |
| Subdominio de gestión | `exchange-rates_traefik:3001` | TLS obligatorio; restringir con Access List |

NPM no arranca si el destino de un proxy host no resuelve. Mientras existan estos tres, **no dejar caído `exchange-rates_traefik`**: un reinicio de NPM tiraría todos los dominios del VPS.

## 7. Verificar desde fuera

```bash
A=https://rates-api.jeaninformatico.com
curl -s $A/v1 | head -c 40                                      # version 0.0.025
curl -s -o /dev/null -w '%{http_code}\n' $A/v1/ve/bcv/usd/history        # antes 502
curl -s -o /dev/null -w '%{http_code}\n' $A/v1/public/widget/ve/bcv      # antes 404
```

Saltos de proxy: agotar el límite desde una conexión y comprobar que otra, por ejemplo la del teléfono, sigue recibiendo 401 y no 429.

```bash
for i in $(seq 1 22); do curl -s -o /dev/null -w '%{http_code}\n' -H 'content-type: application/json' \
  -d '{"email":"nadie@example.com","password":"clave-incorrecta-1"}' $A/auth/login; done | sort | uniq -c   # 20 × 401, 2 × 429
```

## 8. Primer administrador

```bash
A=http://127.0.0.1:8181
read -rp 'Email: ' EMAIL; read -rsp 'Clave: ' PASS; echo
printf '{"email":"%s","password":"%s"}' "$EMAIL" "$PASS" \
  | curl -s -o /dev/null -w '%{http_code}\n' -H 'content-type: application/json' -d @- $A/auth/register; unset PASS
auth() { printf 'Authorization: Bearer %s' "$(cat secrets/rest_api_admin_api_token.txt)"; }
curl -s -H @<(auth) "$A/admin/users?email=$EMAIL"               # copiar el "id"
curl -s -X PUT -H @<(auth) -H 'content-type: application/json' -d '{"roles":["super_admin"]}' $A/admin/users/<id>/staff-roles
```

La clave no puede llevar `"` ni `\`. Entrar en la app de gestión con esa cuenta.

## 9. ⚠️ Backups

Requiere `backup-stack` instalado y configurado en el host ([su README](https://github.com/fenix-core/backup-stack)). Hacerlo el mismo día: desde el paso 5 hay datos que no se pueden volver a obtener.

```bash
sudo cp backup/exchange-rates.env.example /etc/backup-stack/targets/exchange-rates.env
sudo nano /etc/backup-stack/targets/exchange-rates.env      # HC_URL y HC_URL_RESTORE: su URL, o "" si no se usan
sudo backup-stack run exchange-rates
sudo backup-stack restore-test exchange-rates
sudo backup-stack schedule && sudo backup-stack status
```

## Volver atrás

```bash
docker compose --profile all --profile admin down
(cd "$OLD" && docker compose up -d)
```

Devolver el proxy host de la API en NPM a su destino anterior y **deshabilitar los otros dos**, porque su destino ya no existe. La base nueva se conserva: la versión vieja no la usa.

## Al terminar

1. Actualizar [`current-state.md`](../context/current-state.md) con lo desplegado y la fecha.
2. Marcar el despliegue en la [Fase 2](../checklists/fase-2-web-frontend-ads.md) y los backups en [transversales](../checklists/cross-cutting.md). El gráfico histórico y el widget quedan desbloqueados.
3. Unos días después, borrar la carpeta y los volúmenes del stack viejo, tras revisar su contenido.
