# Procedencia y revision de uso (2026-11-27)

## Proyecto de origen

Referencia proporcionada por el autor:

> Ocampo Palacios, Sebastián (2026). *Hacia un Refugio Económico: Interacción de los desastres con el mercado de vivienda en México*. Trabajo en proceso (WiP).

CHIRPS Mexico recupera e independiza componentes metodologicos y computacionales
de ese proyecto. Esta atribucion no presenta el producto como un articulo
causal ni atribuye resultados no verificados al trabajo en proceso.
No se dispone aqui de DOI, URL o editorial para esa referencia.

La procedencia computacional descrita abajo es distinta de las fuentes de
precipitacion CHIRPS y territorio INEGI, cuyas atribuciones deben conservarse.
La cita del proyecto de origen no concede licencias de terceros.

Origen: socapal/A01_Tesis, rama vivienda-desastres, checkpoint
`277a2cfb86c604f50fe4e5b01fd4af01668db37c`. No se copio su historial.
R/espacial.R deriva de helper_chirps_v3_core.R; R/archivo.R conserva solo
las funciones municipales de helper_chirps_daily_archive.R. El paso 01
adapta 20261011_0_ProductorCHIRPSv3.R y elimina rutas e identidades legacy.
R/mensual.R deriva de 20261013_0_ConsumoCHIRPSv3_Mensual.R; las pruebas
espaciales y de archivo derivan de tests/test_chirps_v3_core.R.
Todos esos archivos estaban bajo C02S04C_Investigacion/Scripts/.
Los pasos 02/03 son entradas nuevas, no importan productores de la tesis.

Los hashes geograficos provienen del manifest local congelado del diario
2015-2025; ese manifest no estaba versionado en el checkpoint. MGI 2025 es
la atribucion confirmada por el autor, no una inferencia del nombre 00mun.
No se copian geometria ni datos diarios/mensuales.

## Distribucion y transporte (revision 2026-12-01)

El [repositorio CHC](https://data.chc.ucsb.edu/) recomienda FTP pasivo para
scripts y rsync para replicas grandes. Se conserva v3 daily/final/rnl, nombres
y fechas, con bases explicitas FTP y HTTPS en R/descarga.R.
La [guia oficial de consumo](https://github.com/chc-ucsb/chc-data-download#downloading-politely)
recomienda una solicitud por segundo o menos por IP publica y advierte de bloqueos
por horas. Los 2 + U(0,1) segundos y tres intentos son decisiones REC, no valores
prescritos por CHC. Se respetan Retry-After y bloqueos, sin fallback de protocolo.

Evaluacion de [ropensci/chirps](https://github.com/ropensci/chirps) y su
[documentacion](https://docs.ropensci.org/chirps/): get_chirps_raw construye URLs
HTTPS v3 final/rnl y devuelve SpatRaster original, sin agregar municipalmente.
La interfaz inspeccionada no expone FTP. En
[remote.R](https://github.com/ropensci/chirps/blob/master/R/remote.R), comprueba
extremos con HEAD/httr::RETRY (cuatro intentos), detiene 403/404 y trata 429;
configura GDAL con tres reintentos y demora de dos segundos, luego lee /vsicurl/.
No se observa una pausa global 2+U(0,1) entre todas las lecturas GDAL. Esto no
equivale al contrato local de temporales, hashes y manifests de REC. No se agrega
chirps; curl se incorpora para obtener estados/cabeceras, controlar FTP pasivo
y mantener descarga secuencial a disco. La revision corresponde al codigo remoto
consultado en esta fecha, no a todas las versiones publicadas del paquete.

Cambiar codigo o protocolo cambia la identidad del productor. Conservar destinos
anteriores y usar uno nuevo; no se aceptan firmas antiguas ni se debilitan hashes.
La disponibilidad comprobada por protocolo se registra en [validacion](VALIDACION.md).

## Derechos y pendientes de publicacion

No se encontro LICENSE/COPYING en el checkpoint. El propietario debe
confirmar autoria, derechos y licencia del codigo; no se presume MIT.
Esta preparacion local no autoriza redistribuir codigo de terceros.

La pagina especifica [CHIRPS v3](https://www.chc.ucsb.edu/data/chirps3)
identifica el producto y su desagregacion rnl. La informacion indexada de
licencia menciona tanto dominio publico como CC BY 4.0; antes de distribuir
datos se debe confirmar el aviso aplicable al producto y conservar atribucion
y cita oficial. No extrapolar automaticamente la licencia de CHIRPS v2.

Los [terminos INEGI](https://www.inegi.org.mx/inegi/terminos.html) permiten
reutilizar informacion con credito y metadatos; los productos transformados
deben identificarse como tales y no sugerir aval oficial. Para la geometria:
Fuente: INEGI, Marco Geoestadistico Integrado 2025. No redistribuida aqui.

Pendientes: licencia de codigo, acceso publico a la geometria exacta,
restauracion limpia de dependencias, corrida pequena autorizada y contraste
numerico contra el archivo original. No hay afirmacion de equivalencia
numerica real del nuevo ejecutor hasta completar ese contraste.
