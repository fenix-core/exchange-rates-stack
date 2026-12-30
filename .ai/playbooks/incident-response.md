# Responder a un incidente

Adaptado del playbook de OptiBienestar, que usa el mismo tipo de servidor. Comandos desde `deployment/`. El servidor es compartido: diagnosticar primero y confirmar antes de cambiar algo.

## 1. Ubicar la falla

```bash
docker compose --profile all ps
curl -i http://127.0.0.1:8181/health/live     # el proceso responde
curl -i http://127.0.0.1:8181/health/ready    # y sus dependencias también
docker compose logs --tail=200 rest-api
```

| Síntoma | Dónde mirar |
|---|---|
| Responde en el servidor pero no por el dominio | Borde: nginx-proxy-manager, certificado o Cloudflare (paso 3) |
| `live` responde y `ready` falla | Postgres o Redis |
| 502 en `/v1` con `live` sano | El proveedor externo, o una API sin persistencia: ver los logs |
| No se actualiza la tasa del BCV y el log dice `BCV: request failed` con `certificate` | Certificado del BCV (paso 7) |
| El contenedor se reinicia | Configuración inválida (la API lista todos los errores al arrancar) o memoria |
| Falla desde el último despliegue | Volver atrás (paso 2) |

Memoria: `docker inspect` puede decir `OOMKilled=false` después de un reinicio. Confirmar con `journalctl -k | grep -i oom`.

## 2. Volver a la versión anterior

```bash
./deploy.sh rest-api <tag-anterior>
```

No deshace migraciones. Si la versión nueva aplicó una que la anterior no soporta, corregir hacia adelante con otra migración.

## 3. Borde

- nginx-proxy-manager vive en `secure-reverse-proxy`; sus proxy hosts están en su propia base, no en git.
- Si ningún dominio del VPS responde, revisar sus logs: no arranca cuando el destino de un proxy host no resuelve (`host not found in upstream`). Levantar ese contenedor o deshabilitar el host, avisando a su dueño.
- Destinos de este stack: `exchange-rates-stack_traefik:8181` (API), `:3000` (portal) y `:3001` (app de gestión).

## 4. Restaurar datos

Requiere que el target de `backup-stack` esté instalado: ver el [estado del ecosistema](../context/current-state.md). Los comandos están en el README de [`backup-stack`](https://github.com/fenix-core/backup-stack).

1. Restaurar siempre en una base **nueva**, nunca sobre la que está en uso.
2. Verificar que `app.rates` tenga datos y su fecha más reciente.
3. El cambio de base lo decide una persona, con la API detenida.
4. Borrar el dump descifrado.

## 5. Sospecha de intrusión

No reiniciar ni apagar: se pierde evidencia. Cortar el tráfico, revisar accesos (`last`, `journalctl -u ssh`) y rotar **todos** los secretos en la misma ventana.

## 6. Cierre

Anotar qué pasó, la causa, cómo se resolvió y qué lo evitaría. Lo que genere trabajo va al [checklist](../checklist.md).

## 7. Certificado del BCV no válido

La API valida el certificado del BCV. Si el banco cambia de emisor o lo deja vencer, su tasa deja de actualizarse; las ya guardadas se siguen sirviendo.

1. Ver qué certificado entrega: `openssl s_client -connect www.bcv.org.ve:443 -servername www.bcv.org.ve </dev/null`. Si el emisor o el dominio no son creíbles, no seguir: puede ser una intercepción.
2. Aceptarlo por un tiempo, sin reiniciar nada (permiso `providers:tls_write`, o `ADMIN_API_TOKEN`). Al activarlo, la API busca la tasa en ese momento:

   ```bash
   curl -X PUT https://<dominio-api>/admin/providers/ve_bcv/tls-exception \
     -H "Authorization: Bearer $ADMIN_API_TOKEN" -H 'Content-Type: application/json' \
     -d '{"hours": 24}'
   ```

   Sin `hours` dura 7 días; el máximo es 30. Mientras esté activa, quien intercepte esa conexión puede falsear la tasa: compararla con la que publica el banco.
3. Corregir de fondo: agregar el intermedio nuevo en `src/providers/ve/certs/` de la API y publicar una versión.
4. Quitar la excepción con `DELETE` en la misma ruta.
