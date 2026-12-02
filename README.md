# CHIRPS México

*Infraestructura reproducible de datos municipales de precipitación.*
Un producto de Refugio Económico.

**Prepublicación: v0.1.0-alpha.1.** Transforma CHIRPS v3 final/rnl a resolución
nativa 0.05 grados en series municipio-día y municipio-mes, en milímetros.
La extracción municipal usa promedio ponderado por área. El autor reporta un piloto
operacional satisfactorio con el transporte anterior; el nuevo FTP y el contraste
histórico siguen pendientes; no es un producto oficial de INEGI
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

## Protocolo y consumo responsable

En config/local.json, `"usar_ftp": true` selecciona FTP pasivo (ejemplo recomendado
por UCSB); `false` selecciona HTTPS. Si se omite, se conserva HTTPS. No se aceptan
textos como `"true"` ni se cambia automaticamente de protocolo.
La prueba local HTTPS paso; FTP devolvio acceso denegado al directorio y no esta
validado operacionalmente. Si su red no permite FTP, seleccione HTTPS explicitamente
en un destino nuevo. No cambie protocolo para eludir bloqueos.

Se usa curl 8.2.0, una transferencia secuencial por instancia, como maximo tres
intentos transitorios y una pausa REC de 2 + U(0,1) segundos antes de cada intento.
Retry-After puede prolongarla; si exige mas de 900 segundos, se detiene y se indica
el plazo para reanudar. HTTP 403 y 429 persistente detienen la corrida: espere varias
horas. Ejecute una sola instancia; otros equipos comparten el limite por IP publica.
Las pausas no garantizan ausencia de bloqueos. No se redescargan archivos validados.
Fuentes y comparacion tecnica: [procedencia](docs/PROCEDENCIA_Y_USO.md).

## Archivos resultantes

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

## Pipeline y requisitos

1. Descarga explicita y extraccion municipal: scripts/01_descargar.R.
2. Consolidacion diaria: scripts/02_consolidar.R.
3. Indicadores mensuales: scripts/03_mensual.R.

Los pasos 2 y 3 son independientes y no descargan. source() no inicia descargas.
Arrow requiere ZSTD. En Linux pueden requerirse GDAL, GEOS, PROJ y udunits2;
esa plataforma no esta certificada. Se exige geometria MGI 2025 equivalente a
2478 unidades y hashes de referencia, no solo igualdad de conteos.
El horizonte original de referencia es 2015-2025.

## Procedencia y navegacion

El producto deriva de componentes del proyecto de Sebastian Ocampo Palacios
(2026, WiP), *Hacia un Refugio Económico: Interacción de los desastres con el
mercado de vivienda en México*. La [referencia completa](docs/PROCEDENCIA_Y_USO.md)
distingue ese origen de las fuentes CHIRPS e INEGI y sus condiciones de uso.
La licencia de codigo y las condiciones de distribucion siguen pendientes.

Consulte el [mapa](MAPA_DEL_REPO.md), la [memoria de decisiones](docs/DECISION_LOG.md),
los [pendientes](docs/OPEN_QUESTIONS.md) y la [validacion](docs/VALIDACION.md).
El producto opera independientemente de la investigacion original.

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

La [validacion](docs/VALIDACION.md) distingue el piloto reportado por el usuario,
las pruebas sinteticas y la descarga minima HTTPS observada. No se ha repetido
el piloto municipal completo con el nuevo transporte ni el contraste historico.
