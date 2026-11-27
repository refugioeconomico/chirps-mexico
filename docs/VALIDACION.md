# Validacion de la extraccion local, 2026-11-27

Ejecutado sin descargas ni datos reales:
- test_mensual.R: aprobado. Buffer 3/5 dias, NA, ceros, duplicados,
  claves incompatibles, exclusiones de diciembre y febrero inalterado.
- test_espacial.R: aprobado. Claves directas/compuestas, reparacion,
  disolucion, fin de mes/bisiesto, sentinel -9999, promedio 0/10/NoData = 5,
  cero, ausencia de soporte como NA y negativos rechazados.

test_espacial_archivo.R no pudo ejecutarse por dependencia local:
Windows Control de aplicaciones bloqueo bit.dll, requerido por Arrow.
No se reinstalaron paquetes ni se modifico la politica de seguridad.
Quedan pendientes los roundtrips Parquet, ZSTD, hashes de archivo,
conflictos y fallos de rename que ese archivo de pruebas contiene.

Las pruebas espaciales emiten avisos tidyselect por selectores .data
heredados; no hubo fallos de esas comprobaciones. El workflow CI esta
preparado, no ejecutado. renv.lock registra versiones instaladas y sus
dependencias transitivas; no se ha probado una restauracion limpia.

No se declara equivalencia numerica con la base real ni preparacion
para produccion hasta resolver esos pendientes y autorizar un piloto.
