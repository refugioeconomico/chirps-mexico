# CHIRPS México

*Infraestructura reproducible de datos municipales de precipitación.*
Un producto de Refugio Económico.

**Prepublicación: v0.1.0-alpha.1.** Transforma CHIRPS v3 final/rnl a resolución
nativa 0.05 grados en series municipio-día y municipio-mes, en milímetros.
La extracción municipal usa promedio ponderado por área. El piloto operacional
y el contraste histórico siguen pendientes; no es un producto oficial de INEGI
ni de UCSB. Consulte [variables y límites](docs/DICCIONARIO.md).

## Inicio para usuarios

Descargue el ZIP o clone el repositorio y abra R en la raíz del proyecto.
Con R 4.5.2, restaure el entorno explícitamente:

```r
install.packages('renv') # solo si falta
renv::restore()
renv::load()
```

Se requiere internet para instalar paquetes y descargar CHIRPS. La restauración
limpia sigue pendiente: el lockfile conserva versiones originales; los binarios
candidatos de Windows se documentan en [validación](docs/VALIDACION.md).
No sustituya versiones o hashes para saltar una incompatibilidad.

Obtenga la geometría exacta MGI 2025 y copie config/ejemplo.json a config/local.json.
Ajuste municipios_path y output_dir; para un piloto use un destino nuevo como
`C:/CHIRPS_datos/piloto_alpha1` y conserve enero de 2015 en el ejemplo.
Use `/` en rutas Windows. Las rutas relativas parten de la raíz del proyecto.
El código admite meses completos desde febrero de 1981, sujeto a disponibilidad
de CHIRPS final; necesita cuatro días previos de soporte.

```r
source('R/comun.R')
cargar_helpers()
source('scripts/01_descargar.R')
source('scripts/02_consolidar.R')
source('scripts/03_mensual.R')
descargar('config/local.json') # inicia descargas reales
consolidar('config/local.json')
mensual('config/local.json')
```

La geometría debe pasar los controles existentes antes de producir resultados.
Si no dispone de los archivos exactos, el piloto queda bloqueado.

## Productos

Bajo output_dir se generan anuales `parquet/municipio_dia_YYYY.parquet`,
diario consolidado `derivados/municipio_dia_INICIO_FIN.parquet` y mensual
`derivados/municipio_mes_INICIO_FIN.rds`, con manifiestos de integridad.
Las caches y archivos auxiliares permiten reanudar. El diccionario explica
faltantes, cobertura y unidades. La precipitación no mide daños ni desastres.

## Errores frecuentes

| Problema | Acción |
| --- | --- |
| Dependencias faltantes | Active renv y revise la restauración. |
| JSON inválido | Revise comillas, comas y rutas con / usando el ejemplo. |
| Meses incompletos | Seleccione primer y último día de meses completos. |
| Destino interno rechazado | Use un destino externo; conserve controles Git. |
| Geografía incompatible | Revise archivos, claves, orden y versiones; no modifique hashes. |
| Conflicto de código o manifest | Preserve archivos y use destino nuevo si cambió la versión. |
| Lock existente | Compruebe que no hay un proceso activo antes de recuperar. |

Todo cambio en R/ o scripts/ modifica la firma del productor, incluso mensajes
de error. Las caches de otra versión pueden requerir un destino nuevo.

Para desarrolladores: [guía](docs/DESARROLLO.md), [validación](docs/VALIDACION.md)
y [cambios](CHANGELOG.md). La publicación estable exige piloto, equivalencia
municipal, contraste histórico, restauración limpia y condiciones de uso resueltas.

## Git opcional y destinos

Una distribucion ZIP funciona sin Git. Las rutas relativas se resuelven desde
el proyecto; los destinos se verifican mediante sus ancestros reales, incluidos enlaces.

| Entorno | Destino interno | Destino externo |
| --- | --- | --- |
| Sin repositorio (ZIP), con o sin Git | Permitido | Permitido |
| Repositorio con Git | Solo ignorado y sin archivos versionados | Permitido |
| Repositorio sin Git | Rechazado | Permitido |

Si el destino pertenece a otro repositorio, tambien se aplican sus controles.
Ejemplo externo en Windows: `C:/CHIRPS_datos/diario` (fuera de todo repositorio).
Los errores de consultas Git necesarias detienen la ejecucion.

Antecedente reportado por el usuario: las pruebas sinteticas anteriores pasaron
en Windows con sf 1.1-3, arrow 26.0.1.1 y stringi 1.8.9. Este antecedente no
equivale a una nueva ejecucion de la suite tras el cambio de rutas.

Verificacion del cambio (2026-11-29): `tests/run_tests.R` completo paso en
Windows con R 4.5.2, sin descargar datos. Los dos casos de enlaces simbolicos
se omitieron explicitamente porque Windows no permitio crearlos. Hubo avisos
de locale y deprecaciones tidyselect; no fallos de pruebas. No se modificaron
la metodologia, los controles de integridad ni los hashes de geometria.

Proyecto local en preparacion: precipitacion municipal diaria y mensual de
Mexico con CHIRPS v3 final/rnl, resolucion nativa 0.05 grados. No es un
producto oficial de INEGI ni de UCSB. Remoto: refugioeconomico/chirps-mexico.
Licencia de codigo pendiente; revisar `docs/PROCEDENCIA_Y_USO.md` antes de publicar.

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
