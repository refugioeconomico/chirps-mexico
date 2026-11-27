# Descarga explicita; source() solo define funciones. Ejecutar desde la raiz.
prepare_daily_raster <- function(raw) {
  clean <- terra::ifel(raw == -9999, NA_real_, raw)
  limits <- terra::global(clean, "range", na.rm = TRUE)
  if (any(as.matrix(limits) < 0, na.rm = TRUE)) {
    stop("Negativo distinto de NoData.", call. = FALSE)
  }
  clean
}

# 2. Configuracion y dependencias explicitas.
descargar <- function(config_path) {
  cfg <- leer_config(config_path)
  archive <- cfg$output_dir
  mode <- "history"
  suffix <- ""
  config <- list(chirps_version = "3.0", chirps_daily_variant = "rnl",
                 chirps_resolution = .05, producto = "final", verbose = FALSE)
  packages <- paquetes
  mean_area <- function(r, mun) {
    exactextractr::exact_extract(
      r, mun,
      fun = "weighted_mean", weights = "area", progress = FALSE
    )
  }
  # Prueba el orden de operaciones: el sentinel nunca llega a la media zonal.
  fixture <- function() {
    r <- terra::rast(
      nrows = 1, ncols = 4, xmin = 0, xmax = 4,
      ymin = 0, ymax = 1, crs = "EPSG:4326"
    )
    terra::values(r) <- c(-9999, 0, 10, -9999)
    poly <- function(a, b) sf::st_polygon(list(matrix(c(a, 0, b, 0, b, 1, a, 1, a, 0), ncol = 2, byrow = TRUE)))
    mun <- sf::st_sf(geometry = sf::st_sfc(poly(0, 3), poly(3, 4), crs = 4326))
    clean <- prepare_daily_raster(r)
    z <- mean_area(clean, mun)
    # exactextractr devuelve precision flotante; no exigir igualdad decimal exacta.
    stopifnot(
      abs(z[1] - 5) < 1e-6, is.na(z[2]),
      identical(as.numeric(terra::values(clean)), c(NA_real_, 0, 10, NA_real_))
    )
    support <- mean_area(terra::ifel(is.na(clean), 0, 1), mun)
    stopifnot(abs(support[1] - 2 / 3) < 1e-6, support[2] == 0)
    target <- tempfile("chirps-v3-fixture-")
    dir.create(target)
    on.exit(unlink(target, recursive = TRUE), add = TRUE)
    x <- data.frame(cve_geo = c("01001", "01002"), fecha = as.Date("2025-01-01"), precip_mm_dia = c(0, NA_real_))
    id <- list(version_chirps = "3.0", resolucion = .05, procedencia = "fixture")
    path <- chirps_archive_municipal(x, target, id, list(fecha_descarga = "fixture"))
    chirps_archive_municipal(x, target, id, list(fecha_descarga = "fixture"))
    stopifnot(identical(as.data.frame(arrow::read_parquet(path)), x))
    feb <- x
    feb$fecha <- as.Date("2025-02-01")
    chirps_archive_municipal(feb, target, id, list(fecha_descarga = "fixture"))
    merged <- as.data.frame(arrow::read_parquet(path))
    stopifnot(nrow(merged) == 4L, identical(merged[merged$fecha == as.Date("2025-01-01"), ]$precip_mm_dia, x$precip_mm_dia))
    before <- digest::digest(path, file = TRUE, algo = "sha256")
    conflict <- feb
    conflict$precip_mm_dia[1] <- 99
    stopifnot(
      inherits(try(chirps_archive_municipal(conflict, target, id, list(fecha_descarga = "fixture")), silent = TRUE), "try-error"),
      identical(before, digest::digest(path, file = TRUE, algo = "sha256"))
    )
    bad <- x
    bad$precip_mm_dia[1] <- -1
    stopifnot(inherits(try(chirps_daily_validate(bad, "2025"), silent = TRUE), "try-error"))
    cat("TEST OK: NoData conserva NA; febrero conserva enero; conflicto no sobrescribe; ZSTD.\n")
  }
  # Los fixtures nunca usan el archivo factual como destino.
  # 3. Preparacion de la corrida y seguimiento.
  lock <- chirps_archive_lock(file.path(archive, "piloto"))
  on.exit(unlink(lock, recursive = TRUE), add = TRUE)
  writeLines(as.character(Sys.getpid()), file.path(lock, "pid.txt"))
  for (d in c("fuentes", "cache", "parquet", "diagnosticos", "temporales")) {
    dir.create(file.path(archive, d), recursive = TRUE, showWarnings = FALSE)
  }
  terra::terraOptions(tempdir = file.path(archive, "temporales"), memfrac = .3)
  put_json <- function(x, path, move = fs::file_move) {
    tmp <- tempfile(".json-", tmpdir = dirname(path))
    on.exit(unlink(tmp), add = TRUE)
    jsonlite::write_json(x, tmp, auto_unbox = TRUE, pretty = TRUE, digits = NA, na = "null")
    # Windows puede bloquear brevemente el destino por un lector o antivirus.
    # Reintentar rename sin borrar el estado anterior ni copiar sobre el destino.
    for (retry in seq_len(20L)) {
      err <- tryCatch(
        {
          move(tmp, path)
          NULL
        },
        error = function(e) e
      )
      if (is.null(err)) {
        return(invisible(path))
      }
      if (retry == 20L || !grepl("EPERM|EACCES|EBUSY|sharing violation", conditionMessage(err), ignore.case = TRUE)) stop(err)
      Sys.sleep(min(retry * .25, 2))
    }
  }
  months <- seq(as.Date(cfg$inicio), as.Date(cfg$fin), by = "month")
  finished_months <- character()
  phase <- "preparacion"
  current <- ""
  attempt <- 0L
  completed <- character()
  failure <- NULL
  report <- function() {
    put_json(list(
      pid = Sys.getpid(), estado = phase, fecha = current,
      intento = attempt, dias_validados_mes = length(completed), meses_esperados = length(months),
      meses_validados = length(finished_months), meses_completos = finished_months,
      error = failure, actualizado_utc = format(Sys.time(), tz = "UTC", usetz = TRUE)
    ), file.path(archive, paste0("estado", suffix, ".json")))
  }
  tryCatch(
    {
      report()
      # 4. Geografia e identidad cientifica.
      municipios <- validar_geografia(cfg)
      stopifnot(
        nrow(municipios) == 2478L, !anyDuplicated(municipios$cve_geo),
        all(sf::st_is_valid(municipios)), !is.na(sf::st_crs(municipios))
      )
      base <- paste0("https://data.chc.ucsb.edu/products/CHIRPS/v3.0/daily/final/", config$chirps_daily_variant, "/")
      identity <- list(
        version_chirps = "3.0", variante_diaria = config$chirps_daily_variant,
        producto = "final", resolucion = .05, fuente_desagregacion_diaria = if (config$chirps_daily_variant == "rnl") "ERA5" else "IMERG Late V07",
        unidad = "mm", procedencia = base, politica_nodata = "-9999 a NA antes de crop y extraccion",
        ponderacion = "exactextractr weighted_mean weights=area",
        municipios_sha256 = digest::digest(municipios, algo = "sha256"),
        codigo_sha256 = firma_codigo()
      )
      provenance <- list(
        config = config, identidad = identity,
        ejecutor_sha256 = firma_codigo(),
        geografia_declarada = "Marco Geoestadistico Integrado 2025 de INEGI; confirmado por el autor; fijo en toda la corrida",
        meses_solicitados = format(months, "%Y-%m"),
        paquetes = as.list(setNames(vapply(packages, function(p) as.character(packageVersion(p)), character(1)), packages))
      )
      put_json(provenance, file.path(archive, paste0("procedencia_ejecucion", suffix, ".json")))
      # Conservar solo los dos hashes historicos ya autorizados y el codigo actual.
      # Fuente, geografia y hash del archivo siguen siendo obligatorios.
      compatible_code <- provenance$ejecutor_sha256
      year_cache <- new.env(parent = emptyenv())
      complete_month <- function(start, end) {
        path <- file.path(archive, "parquet", paste0("municipio_dia_", format(start, "%Y"), ".parquet"))
        m <- chirps_archive_existing(path, identity)
        if (is.null(m)) {
          return(FALSE)
        }
        # Releer el anual solo si cambia su hash; cada consulta verifica el archivo.
        if (!identical(year_cache$key, paste(path, m$sha256))) {
          year_cache$x <- chirps_daily_validate(as.data.frame(arrow::read_parquet(path)), format(start, "%Y"))
          year_cache$key <- paste(path, m$sha256)
        }
        x <- year_cache$x
        z <- x[x$fecha >= start & x$fecha <= end, ]
        nrow(z) == 2478L * length(seq(start, end, by = "day")) &&
          setequal(z$cve_geo, municipios$cve_geo) && setequal(z$fecha, seq(start, end, by = "day"))
      }
      cleanup_sources <- function(start, end) {
        # Solo TIFF de este producto, con hash verificado y mes ya publicado.
        for (day in as.character(seq(start - 4, end, by = "day"))) {
          f <- file.path(archive, "fuentes", paste0("chirps-v3.0.", config$chirps_daily_variant, ".", format(as.Date(day), "%Y.%m.%d"), ".tif"))
          if (!file.exists(f)) next
          sm <- jsonlite::read_json(paste0(f, ".manifest.json"))
          stopifnot(
            identical(sm$sha256, digest::digest(f, file = TRUE, algo = "sha256")),
            identical(sm$identidad$version_chirps, "3.0"), identical(sm$identidad$variante_diaria, "rnl")
          )
          if (!file.remove(f)) stop("No se pudo eliminar TIFF validado: ", f)
          # Se conserva el manifest original, incluso tras retirar el raster.
        }
      }
      # 5. Lectura/reanudacion y extraccion por mes.
      for (month_index in seq_along(months)) {
        start <- months[month_index]
        end <- month_end(start)
        month_label <- format(start, "%Y-%m")
        completed <- character()
        if (complete_month(start, end)) {
          finished_months <- c(finished_months, month_label)
          cleanup_sources(start, end)
          phase <- "mes_existente_validado"
          report()
          next
        }
        diagnostic_dir <- if (mode == "history") file.path(archive, "diagnosticos", month_label) else file.path(archive, "diagnosticos")
        dir.create(diagnostic_dir, recursive = TRUE, showWarnings = FALSE)
        dates <- seq(start - 4, end, by = "day")
        pieces <- vector("list", length(dates))
        inventory <- vector("list", length(dates))
        for (i in seq_along(dates)) {
          date <- dates[i]
          current <- as.character(date)
          phase <- "descarga"
          report()
          name <- paste0("chirps-v3.0.", config$chirps_daily_variant, ".", format(date, "%Y.%m.%d"), ".tif")
          url <- paste0(base, format(date, "%Y"), "/", name)
          path <- file.path(archive, "fuentes", name)
          source_id <- c(identity, list(url = url, fecha = current))
          cache <- file.path(archive, "cache", paste0(current, ".rds"))
          # Las caches validadas permiten reanudar sin conservar ni bajar otra vez TIFF.
          if (file.exists(cache) || file.exists(paste0(cache, ".manifest.json"))) {
            cm <- jsonlite::read_json(paste0(cache, ".manifest.json"))
            stopifnot(cm$identidad$ejecutor_sha256 %in% compatible_code)
            cache_id <- c(identity, list(
              fuente_sha256 = cm$identidad$fuente_sha256, fecha = current,
              ejecutor_sha256 = cm$identidad$ejecutor_sha256
            ))
            chirps_archive_existing(cache, cache_id)
            sm <- jsonlite::read_json(paste0(path, ".manifest.json"))
            stopifnot(identical(sm$sha256, cm$identidad$fuente_sha256))
            z <- readRDS(cache)
            chirps_daily_validate(z[c("cve_geo", "fecha", "precip_mm_dia")], format(date, "%Y"))
            stopifnot(nrow(z) == 2478L, setequal(z$cve_geo, municipios$cve_geo), all(z$fecha == date))
            inventory[[i]] <- data.frame(fecha = current, archivo = path, url = url, sha256 = sm$sha256, bytes = sm$bytes)
            pieces[[i]] <- z
            completed <- c(completed, current)
            report()
            next
          }
          existing <- chirps_archive_existing(path, source_id)
          if (is.null(existing)) {
            # Reintentar solo transferencia; errores de integridad detienen el piloto.
            transfer <- function(tmp) {
              for (j in 1:3) {
                attempt <<- j
                report()
                ok <- tryCatch(
                  {
                    options(timeout = 900)
                    utils::download.file(url, tmp, mode = "wb", quiet = TRUE)
                    TRUE
                  },
                  error = function(err) FALSE
                )
                if (ok) {
                  return(invisible(NULL))
                }
                if (j < 3) Sys.sleep(5 * j)
              }
              stop("Descarga fallida: ", url)
            }
            chirps_archive_publish(path, transfer, function(tmp) {
              r <- terra::rast(tmp)
              # El TIFF oficial expresa 0.05 como 0.05000000074505806.
              stopifnot(terra::nlyr(r) == 1, all(abs(terra::res(r) - .05) < 1e-8), !is.na(sf::st_crs(terra::crs(r))))
              terra::global(r, "range", na.rm = TRUE)
            }, list(identidad = source_id, fecha_descarga = format(Sys.time(), tz = "UTC", usetz = TRUE)))
          }
          sm <- chirps_archive_existing(path, source_id)
          inventory[[i]] <- data.frame(fecha = current, archivo = path, url = url, sha256 = sm$sha256, bytes = sm$bytes)
          cache <- file.path(archive, "cache", paste0(current, ".rds"))
          cache_id <- c(identity, list(
            fuente_sha256 = sm$sha256, fecha = current,
            ejecutor_sha256 = provenance$ejecutor_sha256
          ))
          cm <- chirps_archive_existing(cache, cache_id)
          if (!is.null(cm)) {
            z <- readRDS(cache)
          } else {
            phase <- "extraccion"
            report()
            raw <- terra::rast(path)
            clean <- prepare_daily_raster(raw)
            crs <- sf::st_crs(terra::crs(clean))
            mun <- if (isTRUE(sf::st_crs(municipios) == crs)) municipios else sf::st_transform(municipios, crs)
            stopifnot(all(sf::st_is_valid(mun)), !any(sf::st_is_empty(mun)))
            bbox <- terra::ext(terra::vect(mun))
            ext <- as.vector(terra::ext(clean))
            mb <- as.vector(bbox)
            stopifnot(mb[1] >= ext[1], mb[2] <= ext[2], mb[3] >= ext[3], mb[4] <= ext[4])
            r <- terra::crop(clean, bbox, snap = "out")
            names(r) <- current
            terra::time(r) <- date
            z <- as.data.frame(extract_daily_municipal(r, mun))
            # NaN por ausencia total de soporte representa NA, no lluvia cero.
            z$precip_mm_dia[is.nan(z$precip_mm_dia)] <- NA_real_
            z$coverage_area <- as.numeric(mean_area(terra::ifel(is.na(r), 0, 1), mun))
            stopifnot(all(is.na(z$precip_mm_dia[z$coverage_area == 0])))
            validate_day <- function(x) {
              chirps_daily_validate(x[c("cve_geo", "fecha", "precip_mm_dia")], format(date, "%Y"))
              stopifnot(
                nrow(x) == 2478L, setequal(x$cve_geo, municipios$cve_geo), all(x$fecha == date),
                all(is.finite(x$coverage_area)), all(x$coverage_area >= 0 & x$coverage_area <= 1)
              )
            }
            validate_day(z)
            chirps_archive_publish(
              cache, function(tmp) saveRDS(z, tmp), function(tmp) validate_day(readRDS(tmp)),
              list(
                identidad = cache_id, crs_raster = terra::crs(raw), resolucion_efectiva = terra::res(raw), crs_municipios = sf::st_crs(mun)$wkt,
                fecha_descarga = sm$fecha_descarga
              )
            )
            rm(raw, clean, r, mun)
            gc()
          }
          pieces[[i]] <- z
          completed <- c(completed, current)
          report()
          cat("VALIDADO", current, "NA", sum(is.na(z$precip_mm_dia)), "\n")
          flush.console()
        }
        # 6. Validacion, consolidacion anual y diagnosticos.
        phase <- "validacion_publicacion"
        report()
        all_days <- dplyr::bind_rows(pieces) |>
          dplyr::arrange(.data$cve_geo, .data$fecha) |>
          dplyr::group_by(.data$cve_geo) |>
          dplyr::mutate(
            acum_3 = slider::slide_dbl(.data$precip_mm_dia, sum, .before = 2, .complete = TRUE),
            acum_5 = slider::slide_dbl(.data$precip_mm_dia, sum, .before = 4, .complete = TRUE)
          ) |>
          dplyr::ungroup()
        month_data <- dplyr::filter(all_days, .data$fecha >= start, .data$fecha <= end)
        daily <- as.data.frame(dplyr::select(month_data, .data$cve_geo, .data$fecha, .data$precip_mm_dia))
        daily <- chirps_daily_validate(daily, format(start, "%Y"))
        stopifnot(
          nrow(daily) == 2478L * length(seq(start, end, by = "day")), setequal(daily$fecha, seq(start, end, by = "day")),
          setequal(daily$cve_geo, municipios$cve_geo)
        )
        record <- list(
          fecha_descarga = format(Sys.time(), tz = "UTC", usetz = TRUE),
          fecha_inicio = as.character(start), fecha_fin = as.character(end), buffer_inicio = as.character(start - 4),
          fuentes = inventory, codigo = provenance
        )
        # Conservar los cuatro dias previos para el consumidor mensual independiente.
        if (month_index == 1L) {
          buffer <- as.data.frame(dplyr::select(
            dplyr::filter(all_days, .data$fecha < start),
            .data$cve_geo, .data$fecha, .data$precip_mm_dia))
          for (anio in unique(format(buffer$fecha, "%Y"))) {
            chirps_archive_municipal(buffer[format(buffer$fecha, "%Y") == anio, ],
                                    file.path(archive, "parquet"), identity, record)
          }
        }
        chirps_archive_municipal(daily, file.path(archive, "parquet"), identity, record)
        safe_max <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
        summary <- month_data |>
          dplyr::group_by(.data$cve_geo) |>
          dplyr::summarise(
            anchor_date = start, dias_validos = sum(!is.na(.data$precip_mm_dia)),
            max_1 = safe_max(.data$precip_mm_dia), max_3 = safe_max(.data$acum_3), max_5 = safe_max(.data$acum_5),
            cobertura_area_media = mean(.data$coverage_area), .groups = "drop"
          )
        readr::write_csv(dplyr::bind_rows(inventory), file.path(diagnostic_dir, "inventario_fuentes.csv"))
        readr::write_csv(month_data, file.path(diagnostic_dir, "cobertura_y_acumulados.csv"))
        readr::write_csv(summary, file.path(diagnostic_dir, "resumen_municipal.csv"))
        # Casos con soporte parcial: candidatos costeros, no clasificacion geografica automatica.
        cases <- summary |>
          dplyr::filter(.data$cobertura_area_media < 1) |>
          dplyr::left_join(sf::st_drop_geometry(municipios), by = "cve_geo") |>
          dplyr::arrange(.data$cobertura_area_media)
        readr::write_csv(cases, file.path(diagnostic_dir, "casos_soporte_parcial.csv"))
        put_json(
          list(
            filas = nrow(daily), municipios = 2478L, dias = length(unique(daily$fecha)),
            faltantes = sum(is.na(daily$precip_mm_dia)), negativos = sum(daily$precip_mm_dia < 0, na.rm = TRUE),
            cuantiles = as.list(stats::quantile(daily$precip_mm_dia, c(0, .25, .5, .75, .9, .95, .99, 1), na.rm = TRUE)),
            max_3 = safe_max(month_data$acum_3), max_5 = safe_max(month_data$acum_5), historico_autorizado = mode == "history"
          ),
          file.path(diagnostic_dir, "resultado.json")
        )
        stopifnot(complete_month(start, end))
        if (mode == "history") cleanup_sources(start, end)
        finished_months <- c(finished_months, month_label)
        phase <- "mes_publicado"
        report()
        rm(pieces, all_days, month_data, daily)
        gc()
      }
      phase <- if (mode == "history") "historico_completo" else "piloto_completo_pendiente_revision"
      report()
    },
    error = function(err) {
      failure <<- conditionMessage(err)
      phase <<- "detenido"
      report()
      stop(err)
    }
  )
}
if (sys.nframe() == 0L) {
  source("R/comun.R")
  cargar_helpers()
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1L) stop("Uso: Rscript scripts/01_descargar.R config/local.json")
  descargar(args[1])
}
