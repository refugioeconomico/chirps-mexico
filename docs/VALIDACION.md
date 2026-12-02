# Validacion de prepublicacion

## Transporte: 2026-12-01

Suite completa tests/run_tests.R aprobada localmente en Windows, R 4.5.2,
sf 1.0-24, arrow 25.0.1, stringi 1.8.7 y curl 8.2.0. Se mantienen dos omisiones
de enlaces por permisos Windows y avisos de locale/tidyselect. Nuevos fixtures:
URLs, booleano y compatibilidad, pausas simuladas, Retry-After numerico/fecha,
reintentos limitados, bloqueos, errores permanentes, temporales e integridad al
reutilizar archivos. Ninguna prueba automatizada consulta CHIRPS.

Pruebas manuales separadas, un TIFF 2025-01-01 por protocolo:
- HTTPS: descarga completa, 14,134,274 bytes; raster legible, una capa y resolucion
  0.05 dentro de tolerancia. SHA256:
  `ab92f3d445cbe6e9712a166e441b22cd3bf1fa7b331ad1c7201595c777acaac2`.
- FTP pasivo: acceso remoto denegado al cambiar al directorio solicitado.
  No se establecio si la causa es ruta, servidor o infraestructura. No validado.
  No se buscaron rutas alternativas ni mecanismos para eludir restricciones.
Los temporales se eliminaron; no se produjo un panel municipal nuevo.

GitHub Actions: workflow local revisado; invoca la suite que incluye transporte.
Consulta remota del commit base bb468c0 devolvio 404. No hay CI verificada para
estos cambios locales; no se hizo push. Queda pendiente comprobar la ejecucion
remota tras publicacion autorizada. No inferir visibilidad a partir del 404.

Antecedente aportado por el usuario (fecha de ejecucion no proporcionada): enero
2025 completo en Windows desde ZIP sin Git, 76,818 observaciones diarias y 2,478
mensuales, con recuperacion de HTTP 429. Corresponde al mecanismo anterior;
no constituye validacion FTP ni auditoria independiente de la geometria.

Se agrega exclusivamente curl 8.2.0 al lockfile; no se actualizan los paquetes
espaciales candidatos. Pendientes: restore limpio, piloto del nuevo ejecutor,
FTP, equivalencia municipal, contraste historico, CI y condiciones de distribucion.
Los registros siguientes conservan el estado observado en sus respectivas fechas.

## Estado actual: 2026-11-29

Suite completa tests/run_tests.R aprobada en Windows, R 4.5.2, sin descargas.
Versiones observadas: sf 1.0-24, arrow 25.0.1, stringi 1.8.7. Aprobados:
rutas ZIP/Git, worktree real, configuracion desde temporal con espacios,
mensual, espacial y archivo (Parquet/ZSTD, hashes, conflictos y reanudacion).
Dos casos de enlaces simbolicos omitidos por permisos de Windows.
Persisten avisos de locale y deprecaciones tidyselect, sin fallos de pruebas.

Antecedente separado del usuario: binarios sf 1.1-3, arrow 26.0.1.1 y
stringi 1.8.9 instalados en Windows con R 4.5; pruebas sinteticas de buffer,
cruce de anio, ceros, faltantes, conflictos y febrero satisfactorias.
Es un conjunto candidato, no el entorno usado en la corrida anterior.

renv.lock permanece intacto. Para actualizarlo se requiere restauracion limpia,
suite sintetica, equivalencia municipal bajo hashes existentes y piloto real
satisfactorio. No se modifican controles para acomodar nuevas versiones.

Pendientes para estable: piloto operacional, geometria exacta equivalente,
contraste numerico con antecedentes, restauracion limpia, CI y condiciones
de distribucion. No se certifica ejecucion real ni compatibilidad Linux.

## Antecedente historico: 2026-11-27

El bloqueo Arrow descrito abajo corresponde a esa fecha y fue superado para
la suite local de 2026-11-29; se conserva como trazabilidad del entorno.

Ejecutado sin descargas ni datos reales:
- test_mensual.R: aprobado. Buffer 3/5 dias, NA, ceros, duplicados,
  claves incompatibles, exclusiones de diciembre y febrero inalterado.
- test_espacial.R: aprobado. Claves directas/compuestas, reparacion,
  disolucion, fin de mes/bisiesto, sentinel -9999, promedio 0/10/NoData = 5,
  cero, ausencia de soporte como NA y negativos rechazados.

test_espacial_archivo.R no pudo ejecutarse por dependencia local:
Windows Control de aplicaciones bloqueo bit.dll, requerido por Arrow.
No se reinstalaron paquetes ni se modifico la politica de seguridad.
En esa fecha quedaron pendientes los roundtrips Parquet, ZSTD, hashes de archivo,
conflictos y fallos de rename que ese archivo de pruebas contiene.

Las pruebas espaciales emiten avisos tidyselect por selectores .data
heredados; no hubo fallos de esas comprobaciones. El workflow CI esta
preparado, no ejecutado. renv.lock registra versiones instaladas y sus
dependencias transitivas; no se ha probado una restauracion limpia.

No se declara equivalencia numerica con la base real ni preparacion
para produccion hasta resolver esos pendientes y autorizar un piloto.

## Revision documental: 2026-11-30

No se ejecutaron nuevamente pruebas computacionales. Se normalizaron documentos
y referencias; los resultados del 29 de noviembre permanecen como ultima
evidencia local registrada. Criterios de cierre: [preguntas abiertas](OPEN_QUESTIONS.md).
La consulta de metadatos remotos devolvio 404; la privacidad no se pudo verificar
y no se cambio la visibilidad. No se realizaron push, tags ni releases.
