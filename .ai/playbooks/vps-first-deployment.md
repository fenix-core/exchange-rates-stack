# Primer despliegue del stack en el VPS

Reemplaza una API que corre sola y sin base de datos por este stack completo: API con persistencia, portal, app de gestión y backups. Para las actualizaciones siguientes basta `./deploy.sh` ([README](../../README.md)).

**Ejecutado en el VPS el 2026-12-28** con API `0.0.026`, web `0.0.007`, frontend `0.0.005` y Postgres 15.20. **No probado:** `backup-stack`. Esta guía recoge lo que se hizo: el stack nuevo queda junto al viejo y el corte es solo cambiar el destino en NPM, sin apagar nada.

El servidor es compartido: quien ejecuta confirma cada paso marcado con ⚠️. Los pasos 1 a 6 no afectan a la API que está en línea.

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

- La carpeta del compose viejo (`OLD`) y cómo se llama su proyecto. El stack nuevo necesita otro nombre de proyecto.
- Si el contenedor viejo se llama `rest-api` y comparte red con el nuevo: Docker resuelve ese nombre a cualquiera de los dos. Renombrarlo (`docker rename rest-api exchange-rates-old_rest-api`) y apuntar NPM al nombre nuevo **antes** del paso 5.
- La versión real, por la imagen (`docker inspect`): la que responde la API puede venir de una variable vieja.
- Los nombres de las dos redes. Si son otros, cambiarlos en el paso 3.
- Si hay un Postgres propio del stack viejo (`exchange-rates_postgres-db`) con datos. **Si los tiene, parar:** esta guía empieza con una base vacía.
- A dónde apunta hoy el proxy host `rates-api.jeaninformatico.com` en NPM: hace falta para volver atrás.

## 2. Código y herramientas

```bash
git clone https://github.com/fenix-core/exchange-rates-stack.git /opt/Development/exchange-rates-stack   # ajustar la ruta
cd /opt/Development/exchange-rates-stack/deployment
```

El repositorio es privado: el servidor necesita una deploy key de lectura. Sin ella, copiar un `git bundle` por SSH y dejar `origin` apuntando a GitHub.

Instalar el plugin `docker-rollout`: comandos en el [README](../../README.md), sección de deploy sin downtime.

## 3. Configuración y secretos

`overwrite.env`:

```bash
COMPOSE_PROJECT_NAME="exchange-rates-stack"     # distinto del viejo
REST_API_EXTERNAL_PORT=18181
WEB_EXTERNAL_PORT=18180
FRONTEND_EXTERNAL_PORT=18182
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

## 5. Levantar junto al viejo

Aplica las migraciones y empieza a guardar tasas mientras la API vieja sigue atendiendo.

```bash
docker compose --profile all --profile admin up -d --wait
sleep 10      # Traefik tarda unos segundos en ver las réplicas; antes responde 404
for path in 18181/health/ready 18181/v1/ve/bcv/usd 18181/v1/ve/bcv/usd/history \
            18181/v1/public/widget/ve/bcv 18180/ve 18182/health; do
  curl -s -m 20 -o /dev/null -w "%{http_code} $path\n" "http://127.0.0.1:$path"
done
```

Los seis deben dar **200**. Si alguno falla, ver los logs (`docker compose logs rest-api`) y no seguir.

## 6. Histórico del BCV

**No cortar sin este paso.** Con la base vacía y el BCV ya publicando la tasa del día siguiente, no hay ninguna vigente: el Promedio responde 502 y el portal muestra "No disponible".

1. Descargar del BCV el libro trimestral (`2_1_2d26_smc.xls` y anteriores). Su servidor no envía el certificado intermedio: agregarlo, no desactivar la validación.
2. Importarlo desde la app de gestión o con `POST /admin/providers/ve_bcv/import`, primero en modo de prueba.
3. Comprobar `18181/v1/ve/bcv/usd`, `/v1/ve/promedio` y que `18180/ve` no diga "No disponible". La caché de la API tarda unos 15 minutos en renovarse. Si el Promedio sigue en 502, reenviar `PUT /admin/providers/ve_bcv/affects-average` con su mismo valor, que lo recalcula.

## 7. ⚠️ Corte

En NPM, con `http` y puerto como se indica. El cambio es inmediato y la API vieja sigue encendida.

| Dominio | Destino | Nota |
|---|---|---|
| `rates-api.jeaninformatico.com` | `exchange-rates-stack_traefik:8181` | Editar el que existe |
| Dominios del portal | `exchange-rates-stack_traefik:3000` | Crear DNS y certificado; activar Force SSL |
| Dominio de gestión | `exchange-rates-stack_traefik:3001` | TLS obligatorio; restringir con Access List |

NPM no arranca si el destino de un proxy host no resuelve. Mientras existan estos hosts, **no dejar caído `exchange-rates-stack_traefik`**: un reinicio de NPM tiraría todos los dominios del VPS.

## 8. Verificar desde fuera

```bash
A=https://rates-api.jeaninformatico.com
curl -s $A/v1 | head -c 40                                      # version 0.0.026
curl -s -o /dev/null -w '%{http_code}\n' $A/v1/ve/bcv/usd/history        # antes 502
curl -s -o /dev/null -w '%{http_code}\n' $A/v1/public/widget/ve/bcv      # antes 404
```

Saltos de proxy: agotar el límite desde una conexión y comprobar que otra, por ejemplo la del teléfono, sigue recibiendo 401 y no 429.

```bash
for i in $(seq 1 22); do curl -s -o /dev/null -w '%{http_code}\n' -H 'content-type: application/json' \
  -d '{"email":"nadie@example.com","password":"clave-incorrecta-1"}' $A/auth/login; done | sort | uniq -c   # 20 × 401, 2 × 429
```

## 9. Primer administrador

```bash
A=http://127.0.0.1:18181
read -rp 'Email: ' EMAIL; read -rsp 'Clave: ' PASS; echo
printf '{"email":"%s","password":"%s"}' "$EMAIL" "$PASS" \
  | curl -s -o /dev/null -w '%{http_code}\n' -H 'content-type: application/json' -d @- $A/auth/register; unset PASS
auth() { printf 'Authorization: Bearer %s' "$(cat secrets/rest_api_admin_api_token.txt)"; }
curl -s -H @<(auth) "$A/admin/users?email=$EMAIL"               # copiar el "id"
curl -s -X PUT -H @<(auth) -H 'content-type: application/json' -d '{"roles":["super_admin"]}' $A/admin/users/<id>/staff-roles
```

La clave no puede llevar `"` ni `\`. Entrar en la app de gestión con esa cuenta.

## 10. ⚠️ Backups

Requiere `backup-stack` instalado y configurado en el host ([su README](https://github.com/fenix-core/backup-stack)). Hacerlo el mismo día: desde el paso 5 hay datos que no se pueden volver a obtener.

```bash
sudo cp backup/exchange-rates.env.example /etc/backup-stack/targets/exchange-rates.env
sudo nano /etc/backup-stack/targets/exchange-rates.env      # HC_URL y HC_URL_RESTORE: su URL, o "" si no se usan
sudo backup-stack run exchange-rates
sudo backup-stack restore-test exchange-rates
sudo backup-stack schedule && sudo backup-stack status
```

## Volver atrás

Devolver en NPM el host de la API a `exchange-rates-old_rest-api`, con el puerto que tenía. No hay que apagar nada. No usar `docker compose down`/`up` del stack viejo: su compose fija otra versión y no incluye la red de NPM.

## Al terminar

1. Actualizar [`current-state.md`](../context/current-state.md) con lo desplegado y la fecha.
2. Marcar el despliegue en la [Fase 2](../checklists/fase-2-web-frontend-ads.md) y los backups en [transversales](../checklists/cross-cutting.md). El gráfico histórico y el widget quedan desbloqueados.
3. Unos días después, borrar el contenedor, la carpeta y los volúmenes del stack viejo, tras revisar su contenido.
