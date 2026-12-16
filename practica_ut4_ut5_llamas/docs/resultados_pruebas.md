# Resultados verificados

Fecha: 16/12/2026. Ejecución local en Docker Desktop.

## Servicios

`web-llamas` (Nginx) y `sftp-llamas` (atmoz/sftp) están activos. Puertos: HTTP 8090, HTTPS 8453 y SFTP 2222.

## Pruebas

| Comprobación | Resultado |
|---|---:|
| `nginx -t` | Correcto |
| `nautica.local` por HTTP | 301 hacia HTTPS |
| `nautica.local` por HTTPS | 200 |
| `tienda.local` por HTTP | 200 |
| `/admin/` sin credenciales | 401 |
| `/admin/` con credenciales válidas | 200 |
| `/no-existe` | 404 |
| Carga SFTP de ambas páginas | Exitosa para `webnautica` y `webtienda` |
| Entrega SFTP → volumen de Nginx | Verificada: ambos sitios muestran el contenido actualizado |
| Certificado | SAN para ambos nombres; válido del 16/12/2026 al 16/12/2027 |

## Resumen agregado de logs web de Náutica

| Estado | Ruta | Peticiones |
|---|---|---:|
| 200 | `/` | 5 |
| 200 | `/admin/` autorizado | 3 |
| 301 | `/` | 1 |
| 401 | `/admin/` | 3 |
| 404 | `/no-existe` | 2 |

Tienda registró 6 respuestas 200 en `/` durante las comprobaciones. Los ficheros de log crudos no se incluyen en el ZIP. No se guardan transcripciones ni logs de sesión SFTP.

El enunciado solicita un informe GoAccess. No se generó: la revisión automática bloqueó montar estos logs en la imagen externa de GoAccess por riesgo de exponer datos de peticiones a un tercero. Se incluye este resumen agregado calculado localmente.

En la carpeta local preparada, `.local-lab-secrets.txt` conserva las credenciales de laboratorio y está excluido de Git y del ZIP. No compartirlo.




