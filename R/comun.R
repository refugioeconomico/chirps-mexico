# Configuracion sin instalacion, descargas ni escrituras implicitas.
paquetes <- c("curl", "arrow", "fs", "digest", "jsonlite", "terra", "sf", "exactextractr",
              "dplyr", "tidyr", "stringr", "tibble", "slider", "lubridate", "readr")
cargar_helpers <- function() {
  faltan <- paquetes[!vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)]
  if (length(faltan)) stop("Instale las dependencias faltantes: ", paste(faltan, collapse = ", "))
  for (p in c("R/espacial.R", "R/archivo.R", "R/mensual.R", "R/rutas.R", "R/descarga.R")) source(p, local = globalenv())
}

firma_codigo <- function() {
  paths <- sort(c(list.files("R", full.names = TRUE, pattern = "[.]R$"),
                  list.files("scripts", full.names = TRUE, pattern = "[.]R$")))
  digest::digest(vapply(paths, digest::digest, character(1), file = TRUE, algo = "sha256"), algo = "sha256")
}

leer_config <- function(path) {
  if (!file.exists(path)) stop('No existe la configuracion: ', path,
    '. Copie config/ejemplo.json a config/local.json y ajuste sus rutas.')
  x <- tryCatch(jsonlite::read_json(path, simplifyVector = TRUE),
    error = function(e) stop('JSON invalido en ', path, ': ', conditionMessage(e),
      '. Revise comillas, comas y use / en las rutas Windows.'))
  if (!is.list(x)) stop('La configuracion debe ser un objeto JSON; use config/ejemplo.json.')
  if (!"usar_ftp" %in% names(x)) x$usar_ftp <- FALSE
  if (!is.logical(x$usar_ftp) || length(x$usar_ftp) != 1L || is.na(x$usar_ftp))
    stop('usar_ftp debe ser true o false; omitirlo conserva HTTPS.')
  for (key in c("inicio", "fin", "municipios_path", "output_dir")) {
    if (!is.character(x[[key]]) || length(x[[key]]) != 1L || is.na(x[[key]]) || !nzchar(x[[key]])) stop("Falta o es invalido: ", key, '. Use un texto no vacio en config/local.json.')
  }
  fechas <- tryCatch(c(as.Date(x$inicio), as.Date(x$fin)), error = function(e) as.Date(c(NA, NA)))
  if (anyNA(fechas)) stop('Fechas invalidas: use inicio y fin en formato AAAA-MM-DD.')
  inicio <- fechas[1]; fin <- fechas[2]
  if (inicio > fin || inicio < as.Date('1981-01-05')) stop('Periodo invalido: inicio debe preceder a fin y ser >= 1981-01-05.')
  if (format(inicio, '%d') != '01' || fin != month_end(fin)) stop('Seleccione meses completos: inicio el dia 01 y fin el ultimo dia del mes.')
  if (!file.exists(x$municipios_path)) stop('No existe municipios_path: ', x$municipios_path,
    '. Obtenga la geometria MGI 2025 requerida y ajuste la ruta desde la raiz del proyecto.')
  x$output_dir <- chirps_archive_path(x$output_dir, getwd())
  x
}

validar_geografia <- function(cfg) {
  referencia <- jsonlite::read_json("config/geografia_mgi2025.json", simplifyVector = TRUE)
  for (i in seq_len(nrow(referencia$componentes))) {
    f <- file.path(dirname(cfg$municipios_path), referencia$componentes$archivo[i])
    if (!file.exists(f) || !identical(digest::digest(f, file = TRUE, algo = "sha256"),
                                     referencia$componentes$sha256[i])) stop("Componente MGI incompatible: ", f)
  }
  mun <- read_municipalities(cfg$municipios_path)
  if (nrow(mun) != 2478L || !identical(digest::digest(mun, algo = "sha256"),
                                     referencia$sha256_objeto_municipal)) {
    stop("Geografia no equivalente: revisar geometria, claves, atributos, orden y versiones; no omitir control.")
  }
  mun
}

leer_periodo <- function(cfg) {
  inicio <- as.Date(cfg$inicio); fin <- as.Date(cfg$fin)
  mun <- validar_geografia(cfg)
  anios <- unique(format(seq(inicio - 4L, fin, by = "day"), "%Y"))
  partes <- list(); identidad <- NULL; hashes <- list()
  for (anio in anios) {
    path <- file.path(cfg$output_dir, "parquet", paste0("municipio_dia_", anio, ".parquet"))
    m <- jsonlite::read_json(paste0(path, ".manifest.json"))
    id <- m$identidad
    stopifnot(identical(id$version_chirps, "3.0"), identical(id$variante_diaria, "rnl"),
              identical(id$producto, "final"), identical(id$resolucion, .05),
              identical(id$municipios_sha256, digest::digest(mun, algo = "sha256")),
              identical(id$codigo_sha256, firma_codigo()))
    if (is.null(identidad)) identidad <- id
    chirps_archive_existing(path, identidad)
    x <- chirps_daily_validate(as.data.frame(arrow::read_parquet(path)), anio)
    partes[[anio]] <- x[x$fecha >= inicio - 4L & x$fecha <= fin, ]
    hashes[[basename(path)]] <- list(sha256 = m$sha256,
      manifest_sha256 = digest::digest(paste0(path, ".manifest.json"), file = TRUE, algo = "sha256"))
  }
  x <- as.data.frame(dplyr::bind_rows(partes))
  validar_diario_v3(x, 2478L, inicio - 4L, fin)
  stopifnot(setequal(x$cve_geo, mun$cve_geo))
  list(diario = x[x$fecha >= inicio, ], buffer = x[x$fecha < inicio, ],
       identidad = identidad, hashes = hashes)
}

publicar_nuevo <- function(path, escribir, validar, manifest) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  if (file.exists(path) || file.exists(paste0(path, ".manifest.json"))) {
    chirps_archive_existing(path, manifest$identidad)
    validar(path)
    return(invisible(path))
  }
  chirps_archive_publish(path, escribir, validar, manifest)
}
