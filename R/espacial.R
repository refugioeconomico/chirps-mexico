# Nucleo espacial CHIRPS v3. Sin configuracion global ni efectos al cargar.

log_msg <- function(..., verbose = FALSE) {
  if (isTRUE(verbose)) message(format(Sys.time(), "[%Y-%m-%d %H:%M:%S] "), ...)
}

pick_column <- function(data_names, candidates, label) {
  normalized <- toupper(data_names)
  candidate_pos <- match(toupper(candidates), normalized)
  candidate_pos <- candidate_pos[!is.na(candidate_pos)]
  if (!length(candidate_pos)) {
    stop("No se encontro columna para ", label, ". Candidatas: ",
      paste(candidates, collapse = ", "),
      call. = FALSE
    )
  }
  data_names[candidate_pos[[1L]]]
}

read_municipalities <- function(path, verbose = FALSE) {
  if (!file.exists(path)) stop("No existe el archivo municipal: ", path, call. = FALSE)
  log_msg("Leyendo poligonos municipales: ", path, verbose = verbose)
  mun_raw <- sf::st_read(path, quiet = TRUE, stringsAsFactors = FALSE)
  if (!nrow(mun_raw)) stop("El archivo municipal no contiene observaciones.")

  cve_geo_col <- NULL
  cve_ent_col <- NULL
  cve_mun_col <- NULL
  nom_geo_col <- NULL
  if (any(toupper(names(mun_raw)) %in% c("CVEGEO", "CVE_GEO", "CVEGEO_M"))) {
    cve_geo_col <- pick_column(
      names(mun_raw), c("CVEGEO", "CVE_GEO", "CVEGEO_M"),
      "clave geoestadistica municipal"
    )
  } else {
    cve_ent_col <- pick_column(
      names(mun_raw), c("CVE_ENT", "CVEENT", "ENTIDAD"),
      "clave de entidad"
    )
    cve_mun_col <- pick_column(
      names(mun_raw), c("CVE_MUN", "CVEMUN", "MUNICIPIO"),
      "clave municipal"
    )
  }
  if (any(toupper(names(mun_raw)) %in% c("NOMGEO", "NOM_GEO", "NOM_MUN"))) {
    nom_geo_col <- pick_column(
      names(mun_raw), c("NOMGEO", "NOM_GEO", "NOM_MUN"),
      "nombre municipal"
    )
  }

  mun <- mun_raw
  if (!is.null(cve_geo_col)) {
    mun$cve_geo <- stringr::str_pad(
      stringr::str_extract(as.character(mun[[cve_geo_col]]), "[0-9]+"),
      width = 5, side = "left", pad = "0"
    )
  } else {
    mun$cve_geo <- paste0(
      stringr::str_pad(stringr::str_extract(as.character(mun[[cve_ent_col]]), "[0-9]+"),
        width = 2, side = "left", pad = "0"
      ),
      stringr::str_pad(stringr::str_extract(as.character(mun[[cve_mun_col]]), "[0-9]+"),
        width = 3, side = "left", pad = "0"
      )
    )
  }
  mun$nom_mun <- if (!is.null(nom_geo_col)) as.character(mun[[nom_geo_col]]) else NA_character_

  # Mantener el orden cientifico y la representacion del objeto municipal vigente.
  mun <- mun |>
    dplyr::filter(!is.na(.data$cve_geo), nchar(.data$cve_geo) == 5L) |>
    sf::st_make_valid() |>
    sf::st_transform(4326) |>
    dplyr::select(.data$cve_geo, .data$nom_mun, geometry) |>
    dplyr::group_by(.data$cve_geo) |>
    dplyr::summarise(
      nom_mun = dplyr::first(stats::na.omit(.data$nom_mun), default = NA_character_),
      .groups = "drop"
    )
  mun <- mun[!sf::st_is_empty(mun), , drop = FALSE]
  if (anyDuplicated(mun$cve_geo)) stop("Persisten claves duplicadas tras disolver.")
  if (any(!grepl("^[0-9]{5}$", mun$cve_geo))) stop("Clave municipal invalida.")
  mun$area_km2 <- as.numeric(sf::st_area(mun)) / 1e6
  log_msg("Municipios validos: ", nrow(mun), verbose = verbose)
  mun
}

month_end <- function(date) {
  lubridate::ceiling_date(date, unit = "month") - lubridate::days(1)
}

extract_daily_municipal <- function(r, municipios, verbose = FALSE) {
  fechas <- as.Date(terra::time(r))
  if (length(fechas) != terra::nlyr(r) || anyNA(fechas) || anyDuplicated(fechas)) {
    stop("Bandas sin fechas unicas validas.")
  }
  # Ponderar por area sin reproyectar ni remuestrear la precipitacion.
  extracted <- exactextractr::exact_extract(
    x = r, y = municipios, fun = "weighted_mean", weights = "area",
    append_cols = "cve_geo", force_df = TRUE, progress = isTRUE(verbose)
  )
  value_columns <- setdiff(names(extracted), "cve_geo")
  if (length(value_columns) != terra::nlyr(r)) {
    stop("La extraccion zonal no corresponde al numero de capas.")
  }
  date_lookup <- tibble::tibble(
    extraction_column = value_columns,
    fecha = as.Date(terra::time(r))
  )
  extracted |>
    tidyr::pivot_longer(
      cols = dplyr::all_of(value_columns), names_to = "extraction_column",
      values_to = "precip_mm_dia"
    ) |>
    dplyr::left_join(date_lookup, by = "extraction_column") |>
    dplyr::select(.data$cve_geo, .data$fecha, .data$precip_mm_dia) |>
    dplyr::mutate(
      cve_geo = as.character(.data$cve_geo),
      precip_mm_dia = as.numeric(.data$precip_mm_dia)
    )
}
