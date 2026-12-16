# Respuestas de comprensión - UT4 + UT5

**Práctica: Despliegue de Náutica Bahía**  
**Identificación configurada:** llamas

> Respuestas razonadas a las doce preguntas del enunciado. Deben revisarse para poder explicar y defender la configuración.

## 1. Selección del sitio

La cabecera HTTP `Host` indica el nombre de dominio solicitado (por ejemplo, `nautica.local`), y Nginx la utiliza para elegir el bloque `server` adecuado. Si se hace `curl http://localhost:8090/` sin enviar `Host`, Nginx recibe `localhost`, que no coincide con `nautica.local`; por eso respondería el servidor por defecto. En esta configuración, el servidor por defecto cierra la conexión con el código especial 444.

## 2. Servidor por defecto y versión

El servidor por defecto impide que una petición con un nombre desconocido termine mostrando accidentalmente una aplicación. Así se reduce la exposición de sitios y contenidos internos. La cabecera `Server` identifica Nginx, pero con `server_tokens off` no revela su número de versión. Ocultarlo reduce información útil para elegir ataques dirigidos a versiones conocidas, aunque no sustituye a actualizar y proteger el servidor.

## 3. Autenticación y autorización

Autenticación comprueba quién es el usuario; autorización determina qué acciones o recursos tiene permitidos. En el ejercicio, `auth_basic` pide credenciales para entrar en `/admin/`: es autenticación, y la regla que limita esa zona aplica autorización. HTTP básico no cifra el nombre de usuario ni la contraseña: codifica el par en Base64, que se puede recuperar al capturar el tráfico. Por eso se usa HTTPS.

## 4. Certificado autofirmado

TLS cifra el canal en ambos casos, pero un certificado autofirmado no está avalado por una autoridad que el navegador confíe, por lo que no puede verificar con confianza la identidad del sitio. Una CA pública valida la emisión y los navegadores incluyen su cadena de confianza; el usuario no tendría que aceptar una excepción si el nombre y la cadena son correctos. El navegador comprueba que el nombre solicitado coincide con SAN (o CN en certificados antiguos) y que el certificado está dentro de su periodo de validez. También valida la cadena de confianza y otros usos/revocación según el caso.

## 5. Clave privada TLS

Si se publica `nautica.key`, un atacante podría suplantar el servidor o comprometer sesiones, dependiendo de las condiciones y del tipo de clave/protocolo. Hay que retirar el certificado afectado, generar un nuevo par de claves y certificado, desplegarlo y revocar el anterior cuando sea posible. La clave privada nunca debe subirse al repositorio; `.gitignore` excluye `*.key` y `*.pem`, pero aun así se debe revisar el contenido antes de publicar.

## 6. Códigos HTTP y recuentos

`200` significa petición correcta; `301`, redirección permanente; `401`, autenticación requerida o credenciales no válidas; `404`, ruta no encontrada; y `5xx` indica un error del servidor. Durante las pruebas, el registro de Náutica contó 3 respuestas `401` en `/admin/`, 2 respuestas `404` en `/no-existe`, 1 `301` en `/` y 5 respuestas `200` en `/`. `/admin/` autorizado obtuvo otras 3 respuestas `200`. Tienda registró 6 respuestas `200` en `/`. El informe GoAccess no se generó porque el auto-review bloqueó montar logs en la imagen externa; se entrega el recuento agregado local en `docs/resultados_pruebas.md`.

## 7. Enjaulamiento (chroot)

El chroot restringe la vista del proceso SFTP a un subárbol del sistema de archivos. Evita que la cuenta navegue por el resto del servidor usando rutas normales. En la sesión SFTP, `/` aparenta ser la raíz, pero corresponde al directorio personal del usuario dentro del contenedor (por ejemplo, `/home/webnautica`); `web/` es el volumen compartido que corresponde a `sites/nautica` en el anfitrión. No es una barrera contra vulnerabilidades del kernel o del contenedor: no equivale a aislamiento completo del sistema operativo.

## 8. Claves SSH y passphrase

La clave privada es como la llave que conserva quien se conecta; la pública es como la cerradura que se instala en el servidor. El cliente demuestra que posee la privada y el servidor verifica esa prueba con la pública, sin transmitir la privada. La clave evita enviar una contraseña de cuenta y facilita revocar o sustituir credenciales. La passphrase cifra/protege el archivo de clave privada en reposo: si alguien copia el archivo, todavía necesita conocerla para usarlo (salvo que esté desbloqueado en un agente).

## 9. FTP, FTPS y SFTP

FTP transmite normalmente credenciales y datos sin cifrar, utiliza TCP 21 para control y conexiones de datos separadas; en modo activo el servidor inicia la conexión de datos desde el puerto 20, y en pasivo negocia otro puerto, lo que complica cortafuegos/NAT. FTPS añade TLS a FTP y conserva el modelo de conexiones separadas y sus puertos de control (21 explícito o 990 implícito) y datos. SFTP es transferencia de ficheros sobre SSH, normalmente en una única conexión TCP 22, con cifrado y autenticación SSH; suele atravesar cortafuegos con más sencillez. La práctica elige SFTP porque ya usa OpenSSH, permite claves y chroot por usuario, y requiere un solo puerto.

## 10. Recorrido de un despliegue

La persona ejecuta `put index.html web/index.html` desde el cliente SFTP. El cliente establece una conexión SSH al contenedor `sftp-llamas`, autentica con la clave privada y el servidor comprueba la clave pública. El usuario está enjaulado y solo puede escribir en su volumen `web`. Docker monta, por ejemplo, `sites/nautica` del anfitrión en `/home/webnautica/web` del contenedor SFTP y, simultáneamente, en `/var/www/nautica` del contenedor Nginx (solo lectura). Al reemplazarse el fichero del volumen, Nginx sirve el contenido nuevo en la siguiente petición HTTP/HTTPS; no hace falta copiarlo entre contenedores ni reiniciar Nginx.

## 11. Acceso de proveedor y baja de empleado

Para dar acceso a un proveedor solo a tienda, se crea una cuenta SFTP con UID propio, una clave pública propia y un volumen montado únicamente en `sites/tienda`; no se monta la carpeta de Náutica ni se comparte la clave con otros usuarios. Para una baja, se revoca y elimina su clave pública y se deshabilita/elimina la cuenta, además de rotar cualquier secreto compartido al que hubiera tenido acceso. El usuario, su clave y su carpeta son independientes de la configuración de los virtual hosts de Nginx.

## 12. Señales de acceso indebido y vigilancia

En HTTP, muchas respuestas `401` repetidas en `/admin/`, especialmente desde una misma IP o con patrón automatizado, pueden indicar fuerza bruta. En SFTP, muchos intentos de clave fallidos, conexiones desde orígenes inusuales o actividad fuera de horario pueden ser sospechosos. Se vigilan con alertas y métricas: analizar logs de Nginx/SFTP con GoAccess, `awk` o una plataforma centralizada, contar 401 por IP/intervalo y revisar eventos de autenticación de SSH. Conviene definir umbrales, retención y alertas, sin depender de revisar archivos manualmente.

## Nota de ejecución

Los recuentos de la pregunta 6 se obtuvieron de los logs web generados durante las comprobaciones. Los resultados de HTTP se comprobaron en Docker y se resumen en el documento de resultados. El informe GoAccess quedó pendiente por el bloqueo del auto-review al montar logs en una imagen externa. Se omiten las capturas/transcripciones de sesión solicitadas por el usuario.



