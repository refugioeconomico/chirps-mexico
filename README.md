# chirps-mexico

Proyecto local en preparacion: precipitacion municipal diaria y mensual de
Mexico con CHIRPS v3 final/rnl, resolucion nativa 0.05 grados. No es un
producto oficial de INEGI ni de UCSB. Sin remoto ni licencia de codigo
asignada todavia; revisar `docs/PROCEDENCIA_Y_USO.md` antes de publicar.

## Flujo

1. `scripts/01_descargar.R`: descarga explicita, extraccion por area,
   caches verificadas y Parquet anual ZSTD reanudable.
2. `scripts/02_consolidar.R`: valida anuales y publica un diario del periodo.
3. `scripts/03_mensual.R`: consume anuales y deriva metricas mensuales.

Los pasos 2 y 3 son independientes entre si y nunca descargan. No hay
CENAPRED, F/Q, vivienda, estimacion causal ni codigo grafico de la tesis.

## Preparacion

R 4.5.2; dependencias fijadas en `renv.lock`. Instalar renv y ejecutar
`renv::restore()` explicitamente, despues `renv::load()` en la sesion.
Los scripts no instalan paquetes. En Linux se requieren GDAL, GEOS, PROJ
y udunits2; Arrow requiere soporte ZSTD. La restauracion limpia se debe
verificar antes de una primera publicacion.

Obtener la geografia MGI 2025 de INEGI y conservar sus componentes y
metadatos. `config/geografia_mgi2025.json` contiene los hashes de referencia.
No se distribuye la geometria. El control exige equivalencia con 2,478
unidades; no acepta otra geografia por tener el mismo numero de filas.

Crear `config/local.json` a partir de `config/ejemplo.json`, ajustando rutas
y meses completos. Las rutas relativas se resuelven desde la raiz del
proyecto, no desde la carpeta config. El ejemplo solicita solo enero 2015;
para el horizonte original usar 2015-01-01 a 2025-12-31.

Comandos desde la raiz, tras activar la biblioteca de dependencias:

```r
source("tests/run_tests.R") # solo fixtures
source("R/comun.R")
cargar_helpers()
source("scripts/01_descargar.R")
source("scripts/02_consolidar.R")
source("scripts/03_mensual.R")
# Solo ejecutar las siguientes llamadas cuando se desee producir datos:
# descargar("config/local.json")
# consolidar("config/local.json")
# mensual("config/local.json")
```

Tambien hay entradas `Rscript scripts/01_descargar.R config/local.json`
(y analogas 02/03), con la biblioteca disponible en R_LIBS_USER.
`source()` no inicia descargas. Git ignora data/, output/ y configuracion local.

## Reanudacion y limites

Repetir el paso 1 con la misma configuracion y codigo. Se verifican hash,
identidad y cuadricula; solo se omiten meses completos. Datos contradictorios,
codigo diferente, pares archivo/manifest incompletos o locks detienen el flujo.
No borrar un lock sin verificar antes que no haya proceso activo. Los cambios
de codigo requieren otro destino o una migracion revisada; no hay listas de
hashes de productores antiguos aceptados automaticamente.

La escritura usa temporales, validacion y rename por archivo. El Parquet y
su manifest NO forman una transaccion atomica conjunta: un corte entre ambos
se detecta al reanudar y requiere recuperacion manual, nunca sobrescritura ciega.
Se eliminan TIFF propios solo despues de validar el mes; se conservan caches
diarias y sus manifests para reanudar. No se eliminan otros archivos.

Cuatro dias previos se conservan en anuales como soporte auxiliar. No entran
en el consolidado analitico ni en sumas o denominadores mensuales. Para
2015-2025 se esperan 9,956,604 filas analiticas y 327,096 municipio-mes.
El hash sf depende tambien de versiones; una divergencia detiene la corrida
y debe auditarse, no solucionarse eliminando el control.

No se ha ejecutado ninguna descarga ni comparacion real en esta extraccion.
La validacion operacional con una corrida pequena queda pendiente.
