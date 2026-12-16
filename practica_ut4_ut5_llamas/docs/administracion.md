# Administración del servidor de Náutica Bahía

## Arquitectura y puertos

Dos contenedores: `web-llamas` ejecuta Nginx 1.27 Alpine y publica HTTP 8090→80 y HTTPS 8453→443; `sftp-llamas` publica SFTP 2222→22. Los puertos del host se parametrizan con HTTP_PORT, HTTPS_PORT y SFTP_PORT. Nginx sirve `nautica.local` desde `sites/nautica` y `tienda.local` desde `sites/tienda`. El SFTP tiene dos cuentas, `webnautica` (UID 1001) y `webtienda` (UID 1002), cada una montada únicamente sobre su directorio web.

## Archivos y operación

- `docker-compose.yml`: contenedores, puertos y volúmenes.
- `nginx/conf.d/sitios.conf`: virtual hosts, HTTPS, redirección, autenticación, logs separados y servidor por defecto.
- `nginx/auth/htpasswd`: hash APR1 creado localmente por `preparar.sh`; no contiene la contraseña en claro y está excluido de Git.
- `nginx/certs/nautica.crt` y `nautica.key`: certificado autofirmado y clave privada, generados localmente. El certificado dura 365 días desde su generación.
- `ssh-keys/deploy_key.pub`: clave pública montada en las dos cuentas SFTP. La privada se conserva en el equipo de quien despliega y se excluye de Git.
- `sites/`: raíces web compartidas con SFTP; Nginx las monta en solo lectura.
- `logs/`: registros persistidos por volumen.

Validación y recarga: `docker exec web-llamas nginx -t` y, si es correcta, `docker exec web-llamas nginx -s reload`. El certificado del laboratorio debe regenerarse antes de caducar con el comando OpenSSL documentado en `preparar.sh`; en producción se reemplazaría por uno emitido/renovado por una CA.

## Sitios y seguridad

Nautica usa HTTPS y redirige HTTP a HTTPS. `/admin/` requiere autenticación básica; la zona privada está bajo el mismo canal cifrado. Tienda responde por HTTP y HTTPS. Un virtual host por defecto devuelve 444 a nombres no reconocidos. `server_tokens off` oculta la versión. Las cuentas SFTP autentican con clave pública, quedan enjauladas y cada una ve únicamente su directorio `web`. Los cambios web se sirven desde los mismos directorios montados por Nginx. Nunca se versionan claves privadas, certificado privado, hashes de contraseña ni registros.

El certificado autofirmado cifra el tráfico, pero los navegadores no confían en su emisor y muestran un aviso. Es exclusivamente para laboratorio. En producción se necesita dominio y DNS públicos, certificado CA válido, reglas de cortafuegos adecuadas, gestión y rotación de claves, copias de seguridad y monitorización.

## Registros

Nginx persiste `logs/nautica.access.log`, `logs/nautica.error.log`, `logs/tienda.access.log` y `logs/tienda.error.log`; nivel de error `warn`. Se inspeccionan con `grep`/`awk` o GoAccess instalado localmente. La retención y rotación deben definirse antes de producción. No se guardan transcripciones ni logs de sesión SFTP. El informe GoAccess se solicitó, pero el auto-review bloqueó montar estos logs en la imagen externa; se entrega un resumen agregado local.

## Incidencias y verificación

El despliegue se ejecutó y verificó; los resultados agregados están en `docs/resultados_pruebas.md`. Las credenciales aleatorias permanecen en `.local-lab-secrets.txt`, excluido de Git y del ZIP. El certificado de laboratorio se generó localmente. Si Nginx no inicia, revisar `docker compose logs web`, que existan el certificado y `htpasswd`, y ejecutar `nginx -t`. Un error de clave pública en SFTP suele deberse a que no esté montado `deploy_key.pub` en la cuenta correcta o a permisos de la clave privada. Si el SFTP no puede escribir en `sites/` en Linux, el enunciado recomienda `chmod -R a+rwX sites` para este laboratorio.


