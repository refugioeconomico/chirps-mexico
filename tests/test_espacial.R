# Pruebas locales: no descarga, no productor v2, no escrituras sobre datos factuales.
main_test <- function() {
  packages <- c(
    "sf", "terra", "exactextractr", "dplyr", "tidyr", "tibble",
    "stringr", "lubridate", "digest", "jsonlite", "fs"
  )
  missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) stop("Faltan paquetes; no se instalaran: ", paste(missing, collapse = ", "))
  core <- new.env(parent = globalenv())
  producer <- new.env(parent = globalenv())
  source("R/espacial.R", local = core)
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

}
main_test()
