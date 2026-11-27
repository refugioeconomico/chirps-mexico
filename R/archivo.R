chirps_daily_validate <- function(x, year, allow_negative = FALSE) {
  if (!identical(names(x), c('cve_geo', 'fecha', 'precip_mm_dia')) ||
      !is.character(x$cve_geo) || !inherits(x$fecha, 'Date') ||
      !is.numeric(x$precip_mm_dia) || !nrow(x) ||
      anyNA(x[c('cve_geo', 'fecha')]) || anyDuplicated(x[c('cve_geo', 'fecha')]) ||
      any(!grepl('^[0-9]{5}$', x$cve_geo)) || any(format(x$fecha, '%Y') != year) ||
      any(!is.na(x$precip_mm_dia) &
          (!is.finite(x$precip_mm_dia) | (!allow_negative & x$precip_mm_dia < 0)))) {
    stop('Contrato municipio-dia invalido.', call. = FALSE)
  }
  x |> dplyr::arrange(.data$cve_geo, .data$fecha) |> as.data.frame()
}

chirps_daily_merge <- function(old, incoming, year) {
  incoming <- chirps_daily_validate(incoming, year)
  if (is.null(old)) return(incoming)
  old <- chirps_daily_validate(old, year)
  overlap <- dplyr::inner_join(old, incoming, by = c('cve_geo', 'fecha'),
                               suffix = c('_old', '_new'))
  a <- overlap$precip_mm_dia_old; b <- overlap$precip_mm_dia_new
  equal <- (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
  if (!all(equal)) stop('Conflicto diario: una llave existente tiene otro valor.', call. = FALSE)
  added <- dplyr::anti_join(incoming, old, by = c('cve_geo', 'fecha'))
  chirps_daily_validate(dplyr::bind_rows(old, added), year)
}

chirps_archive_lock <- function(path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  lock <- paste0(path, '.lock')
  if (!dir.create(lock, showWarnings = FALSE)) {
    stop('Archivo ocupado o bloqueo pendiente de revision manual: ', lock, call. = FALSE)
  }
  lock
}

chirps_archive_existing <- function(path, identity) {
  sidecar <- paste0(path, '.manifest.json')
  if (!file.exists(path) && !file.exists(sidecar)) return(NULL)
  if (!file.exists(path) || !file.exists(sidecar)) stop('Archivo y manifest incompletos: ', path)
  m <- jsonlite::read_json(sidecar, simplifyVector = FALSE)
  if (!identical(m$estado_validacion, 'validado') ||
      !identical(m$sha256, digest::digest(path, file = TRUE, algo = 'sha256')) ||
      !identical(jsonlite::toJSON(m$identidad, auto_unbox = TRUE, digits = NA),
                 jsonlite::toJSON(identity, auto_unbox = TRUE, digits = NA))) {
    stop('Hash, validacion o procedencia incompatibles: ', path, call. = FALSE)
  }
  m
}

chirps_archive_publish <- function(path, write_data, validate_data, manifest,
                                   move = fs::file_move) {
  # Ambos temporales viven en el mismo directorio: rename, nunca copiar/borrar.
  tmp <- tempfile('.chirps-', tmpdir = dirname(path), fileext = paste0('.', tools::file_ext(path)))
  tmp_manifest <- paste0(tmp, '.json')
  on.exit(unlink(c(tmp, tmp_manifest, paste0(tmp, '.aux.xml'))), add = TRUE)
  write_data(tmp)
  validate_data(tmp)
  manifest$archivo <- basename(path)
  manifest$bytes <- unname(file.info(tmp)$size)
  manifest$sha256 <- digest::digest(tmp, file = TRUE, algo = 'sha256')
  manifest$estado_validacion <- 'validado'
  jsonlite::write_json(manifest, tmp_manifest, auto_unbox = TRUE, pretty = TRUE, digits = NA)
  stopifnot(identical(jsonlite::read_json(tmp_manifest)$sha256, manifest$sha256))
  # fs usa rename del sistema. Un error no tiene fallback destructivo.
  move(tmp, path)
  move(tmp_manifest, paste0(path, '.manifest.json'))
  # Si falla el segundo rename, el siguiente intento detecta la discrepancia.
  chirps_archive_existing(path, manifest$identidad)
  invisible(path)
}

chirps_archive_manifest <- function(identity, dates, records, product) {
  year <- format(min(dates), '%Y')
  complete_dates <- seq(as.Date(paste0(year, '-01-01')), as.Date(paste0(year, '-12-31')), by = 'day')
  list(producto = product, identidad = identity,
       version_chirps = identity$version_chirps, resolucion = identity$resolucion,
       fecha_inicio = as.character(min(dates)), fecha_fin = as.character(max(dates)),
       fechas_disponibles = as.character(sort(unique(dates))),
       meses_disponibles = sort(unique(format(dates, '%Y-%m'))),
       # Date puede almacenar dias como integer o double; comparar el calendario.
       cobertura_temporal_anual_completa = identical(as.character(sort(unique(dates))),
                                                     as.character(complete_dates)),
       fecha_descarga = records[[length(records)]]$fecha_descarga,
       procedencia = identity$procedencia, adquisiciones = records)
}

chirps_archive_municipal <- function(daily, dir, identity, record) {
  year <- unique(format(daily$fecha, '%Y'))
  if (length(year) != 1L) stop('Cada aporte diario debe pertenecer a un anio.')
  path <- file.path(dir, paste0('municipio_dia_', year, '.parquet'))
  lock <- chirps_archive_lock(path)
  on.exit(unlink(lock, recursive = TRUE), add = TRUE)
  m <- chirps_archive_existing(path, identity)
  old <- if (!is.null(m)) as.data.frame(arrow::read_parquet(path)) else NULL
  merged <- chirps_daily_merge(old, daily, year)
  if (!is.null(old) && identical(chirps_daily_validate(old, year), merged)) return(invisible(path))
  records <- c(if (!is.null(m)) m$adquisiciones else list(), list(record))
  manifest <- chirps_archive_manifest(identity, merged$fecha, records, 'municipio-dia')
  manifest$filas <- nrow(merged)
  manifest$municipios <- sort(unique(merged$cve_geo))
  chirps_archive_publish(path,
    function(tmp) arrow::write_parquet(merged, tmp, compression = 'zstd'),
    function(tmp) {
      recovered <- chirps_daily_validate(as.data.frame(arrow::read_parquet(tmp)), year)
      if (!identical(merged, recovered)) stop('Parquet no conserva el contrato o los valores.')
    }, manifest)
}
