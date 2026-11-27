# Pruebas locales: no descarga, no productor v2, no escrituras sobre datos factuales.
main_test <- function() {
  packages <- c(
    "sf", "terra", "exactextractr", "dplyr", "tidyr", "tibble",
    "stringr", "lubridate", "arrow", "digest", "jsonlite", "fs"
  )
  missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) stop("Faltan paquetes; no se instalaran: ", paste(missing, collapse = ", "))
  core <- new.env(parent = globalenv())
  archive <- new.env(parent = globalenv())
  producer <- new.env(parent = globalenv())
  source("R/espacial.R", local = core)
  source("R/archivo.R", local = archive)
  source("scripts/01_descargar.R", local = producer)
  stopifnot(setequal(ls(core), c(
    "log_msg", "pick_column", "read_municipalities",
    "month_end", "extract_daily_municipal"
  )))
  expect_error <- function(expr, pattern) {
    err <- tryCatch(
      {
        force(expr)
        NULL
      },
      error = identity
    )
    stopifnot(inherits(err, "error"), grepl(pattern, conditionMessage(err)))
  }
  tmp <- tempfile("chirps-v3-core-")
  dir.create(tmp)
  # Solo se retiran los fixtures propios dentro del temporal de esta sesion.
  stopifnot(startsWith(
    normalizePath(tmp, winslash = "/"),
    paste0(normalizePath(tempdir(), winslash = "/"), "/")
  ))
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  rectangle <- function(a, b) {
    sf::st_polygon(list(matrix(c(a, 0, b, 0, b, 1, a, 1, a, 0), ncol = 2, byrow = TRUE)))
  }

  # 1. Lectura geografica: claves directas/compuestas, reparacion y disolucion.
  direct <- sf::st_sf(
    CVEGEO = c("1001", "01001", "01002"), NOMGEO = c("Uno", "Uno", "Dos"),
    geometry = sf::st_sfc(rectangle(0, 1), rectangle(1, 2), rectangle(2, 3), crs = 4326)
  )
  direct_path <- file.path(tmp, "direct.shp")
  sf::st_write(direct, direct_path, quiet = TRUE)
  mun <- core$read_municipalities(direct_path)
  stopifnot(
    identical(mun$cve_geo, c("01001", "01002")),
    !anyDuplicated(mun$cve_geo), all(sf::st_is_valid(mun)),
    all(mun$area_km2 > 0), isTRUE(sf::st_crs(mun) == sf::st_crs(4326))
  )
  compound <- direct
  compound$CVEGEO <- NULL
  compound$CVE_ENT <- c("1", "01", "01")
  compound$CVE_MUN <- c("1", "001", "002")
  compound_path <- file.path(tmp, "compound.shp")
  sf::st_write(compound, compound_path, quiet = TRUE)
  stopifnot(identical(core$read_municipalities(compound_path), mun))
  bow <- sf::st_polygon(list(matrix(c(0, 0, 1, 1, 1, 0, 0, 1, 0, 0), ncol = 2, byrow = TRUE)))
  broken <- sf::st_sf(CVEGEO = "01003", geometry = sf::st_sfc(bow, crs = 3857))
  broken_path <- file.path(tmp, "repair.shp")
  sf::st_write(broken, broken_path, quiet = TRUE)
  stopifnot(all(sf::st_is_valid(core$read_municipalities(broken_path))))
  stopifnot(core$pick_column(c("cvegeo", "CVE_ENT"), c("CVEGEO"), "clave") == "cvegeo")
  expect_error(core$pick_column("otra", "CVEGEO", "clave"), "No se encontro")
  cat("OK 1: claves, reparacion, disolucion y unicidad.\n")

  # 2. Calendario y correspondencia de capas/fechas.
  stopifnot(identical(
    as.character(core$month_end(as.Date(c("2025-01-01", "2025-02-01", "2024-02-01", "2025-12-01")))),
    c("2025-01-31", "2025-02-28", "2024-02-29", "2025-12-31")
  ))
  raw <- terra::rast(
    nrows = 1, ncols = 4, xmin = 0, xmax = 4,
    ymin = 0, ymax = 1, crs = "EPSG:4326"
  )
  terra::values(raw) <- c(-9999, 0, 10, -9999)
  clean <- producer$prepare_daily_raster(raw)
  stopifnot(
    identical(as.numeric(terra::values(clean)), c(NA_real_, 0, 10, NA_real_)),
    isTRUE(terra::compareGeom(raw, clean, stopOnError = FALSE))
  )
  spatial <- sf::st_sf(
    cve_geo = c("01001", "01002", "01003"),
    geometry = sf::st_sfc(rectangle(0, 3), rectangle(1, 2), rectangle(3, 4), crs = 4326)
  )
  second <- clean * 2
  raster <- c(clean, second)
  dates <- as.Date(c("2025-01-01", "2025-01-02"))
  terra::time(raster) <- dates
  names(raster) <- as.character(dates)
  daily <- as.data.frame(core$extract_daily_municipal(raster, spatial))
  stopifnot(
    identical(names(daily), c("cve_geo", "fecha", "precip_mm_dia")),
    is.character(daily$cve_geo), inherits(daily$fecha, "Date"),
    is.numeric(daily$precip_mm_dia), nrow(daily) == 6L,
    !anyDuplicated(daily[c("cve_geo", "fecha")])
  )
  stopifnot(
    all(abs(daily$precip_mm_dia[daily$cve_geo == "01001"] - c(5, 10)) < 1e-6),
    all(daily$precip_mm_dia[daily$cve_geo == "01002"] == 0),
    all(is.na(daily$precip_mm_dia[daily$cve_geo == "01003"])),
    identical(daily$fecha[daily$cve_geo == "01001"], dates)
  )
  negative <- raw
  terra::values(negative) <- c(-9999, 0, -1, 10)
  expect_error(producer$prepare_daily_raster(negative), "Negativo distinto de NoData")
  cat("OK 2: calendario, NoData, cero, sin soporte, negativo rechazado y contrato.\n")

  # 3. Archivo anual: identidad, reintentos, conflictos y fallos de publicacion.
  january <- data.frame(
    cve_geo = c("01001", "01002"), fecha = as.Date("2025-01-01"),
    precip_mm_dia = c(0, NA_real_)
  )
  february <- january
  february$fecha <- as.Date("2025-02-01")
  id <- list(version_chirps = "3.0", resolucion = .05, procedencia = "fixture")
  record <- list(fecha_descarga = "fixture")
  path <- archive$chirps_archive_municipal(january, tmp, id, record)
  first_hash <- digest::digest(path, file = TRUE, algo = "sha256")
  archive$chirps_archive_municipal(january, tmp, id, record)
  stopifnot(identical(first_hash, digest::digest(path, file = TRUE, algo = "sha256")))
  archive$chirps_archive_municipal(february, tmp, id, record)
  merged <- as.data.frame(arrow::read_parquet(path))
  stopifnot(identical(merged, archive$chirps_daily_merge(january, february, "2025")))
  m <- archive$chirps_archive_existing(path, id)
  stopifnot(
    !m$cobertura_temporal_anual_completa, length(m$adquisiciones) == 2L,
    setequal(unlist(m$meses_disponibles), c("2025-01", "2025-02"))
  )
  # Arrow R no expone el codec del footer: comprobar capacidad, escritura explicita
  # y roundtrip real, sin agregar otra biblioteca para inspeccionar el Parquet.
  stopifnot(
    arrow::codec_is_available("zstd"),
    any(grepl('compression = "zstd"', deparse(body(archive$chirps_archive_municipal)), fixed = TRUE))
  )
  before <- vapply(c(path, paste0(path, ".manifest.json")), digest::digest,
    character(1),
    file = TRUE, algo = "sha256"
  )
  conflict <- february
  conflict$precip_mm_dia[1] <- 99
  expect_error(archive$chirps_archive_municipal(conflict, tmp, id, record), "Conflicto diario")
  expect_error(archive$chirps_archive_publish(
    path, function(p) arrow::write_parquet(merged, p, compression = "zstd"),
    function(p) stop("validacion simulada"), list(identidad = id)
  ), "validacion simulada")
  expect_error(archive$chirps_archive_publish(
    path, function(p) arrow::write_parquet(merged, p, compression = "zstd"),
    function(p) invisible(arrow::read_parquet(p)), list(identidad = id),
    move = function(...) stop("rename bloqueado")
  ), "rename bloqueado")
  stopifnot(identical(before, vapply(c(path, paste0(path, ".manifest.json")), digest::digest,
    character(1),
    file = TRUE, algo = "sha256"
  )))
  expect_error(
    archive$chirps_archive_existing(path, modifyList(id, list(resolucion = .25))),
    "incompatibles"
  )
  # Un archivo alterado o un segundo rename fallido nunca pueden reanudarse como validos.
  damaged <- file.path(tmp, "damaged.parquet")
  file.copy(path, damaged)
  file.copy(paste0(path, ".manifest.json"), paste0(damaged, ".manifest.json"))
  arrow::write_parquet(conflict, damaged, compression = "zstd")
  expect_error(archive$chirps_archive_existing(damaged, id), "incompatibles")
  broken_pair <- file.path(tmp, "broken.parquet")
  moves <- 0L
  expect_error(archive$chirps_archive_publish(
    broken_pair, function(p) arrow::write_parquet(merged, p, compression = "zstd"),
    function(p) invisible(arrow::read_parquet(p)), list(identidad = id),
    move = function(from, to) {
      moves <<- moves + 1L
      if (moves == 2L) stop("manifest bloqueado")
      fs::file_move(from, to)
    }
  ), "manifest bloqueado")
  expect_error(archive$chirps_archive_existing(broken_pair, id), "incompletos")
  cat("OK 3: ZSTD, enero/febrero, reanudacion, hashes y conflictos sin sobrescritura.\n")

  # 4. Completo se refiere al calendario real, no al almacenamiento interno de Date.
  for (year in c(2024, 2025)) {
    full <- seq(as.Date(paste0(year, "-01-01")), as.Date(paste0(year, "-12-31")), by = "day")
    integer_dates <- structure(as.integer(full), class = "Date")
    double_dates <- structure(as.double(full), class = "Date")
    for (dates in list(integer_dates, double_dates)) {
      stopifnot(
        archive$chirps_archive_manifest(id, dates, list(record), "fixture")$cobertura_temporal_anual_completa,
        !archive$chirps_archive_manifest(id, dates[-15], list(record), "fixture")$cobertura_temporal_anual_completa
      )
    }
  }
  cat("OK 4: cobertura anual completa/parcial, bisiesto y Date integer/double.\n")

}
main_test()
