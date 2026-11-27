validar_diario_v3 <- function(x, municipios_esperados = 2478L,
                              inicio = as.Date("2015-01-01"),
                              fin = as.Date("2025-12-31")) {
  calendario <- seq(inicio, fin, by = "day")
  if (!identical(names(x), c("cve_geo", "fecha", "precip_mm_dia")) ||
    !is.character(x$cve_geo) || !inherits(x$fecha, "Date") ||
    !is.numeric(x$precip_mm_dia)) {
    stop("Contrato diario CHIRPS v3 invalido.")
  }
  if (anyNA(x[c("cve_geo", "fecha")]) ||
    any(!grepl("^[0-9]{5}$", x$cve_geo)) ||
    anyDuplicated(x[c("cve_geo", "fecha")])) {
    stop("Llave diaria invalida o duplicada.")
  }
  if (any(!is.na(x$precip_mm_dia) &
    (!is.finite(x$precip_mm_dia) | x$precip_mm_dia < 0))) {
    stop("Precipitacion negativa o no finita.")
  }
  if (dplyr::n_distinct(x$cve_geo) != municipios_esperados ||
    !setequal(x$fecha, calendario) || nrow(x) != municipios_esperados * length(calendario)) {
    stop("La cuadricula diaria no coincide con el horizonte y universo esperados.")
  }
  # Llave unica, universo y cardinalidad garantizan el producto cartesiano completo.
  invisible(TRUE)
}

validar_manifest_buffer_v3 <- function(m, sha256, principal) {
  id <- m$identidad
  geo <- principal$geografia$sha256_objeto_municipal
  stopifnot(
    identical(m$sha256, sha256), identical(id$version_chirps, "3.0"),
    identical(id$variante_diaria, "rnl"), identical(id$producto, "final"),
    identical(id$resolucion, .05), is.character(geo), length(geo) == 1L,
    !is.na(geo), grepl("^[a-f0-9]{64}$", geo),
    identical(id$municipios_sha256, geo)
  )
  invisible(TRUE)
}

validar_buffer_v3 <- function(buffer, claves, inicio) {
  validar_diario_v3(buffer, length(unique(claves)), inicio - 4L, inicio - 1L)
  if (!setequal(buffer$cve_geo, claves)) stop("Claves municipales del buffer incompatibles.")
  invisible(TRUE)
}

derivar_mensual_v3 <- function(diario, umbral_dia_lluvia_mm = 0, buffer = NULL) {
  if (!is.numeric(umbral_dia_lluvia_mm) || length(umbral_dia_lluvia_mm) != 1L ||
    !is.finite(umbral_dia_lluvia_mm) || umbral_dia_lluvia_mm < 0) {
    stop("Umbral de lluvia invalido.")
  }
  inicio <- min(diario$fecha)
  fin <- max(diario$fecha)
  if (!is.null(buffer)) validar_buffer_v3(buffer, unique(diario$cve_geo), inicio)
  # Calcular sobre toda la serie: las ventanas atraviesan meses y anios.
  continuo <- dplyr::bind_rows(buffer, diario) |>
    dplyr::arrange(.data$cve_geo, .data$fecha) |>
    dplyr::group_by(.data$cve_geo) |>
    dplyr::mutate(
      acumulado_3 = slider::slide_dbl(.data$precip_mm_dia, sum, .before = 2L, .complete = TRUE),
      acumulado_5 = slider::slide_dbl(.data$precip_mm_dia, sum, .before = 4L, .complete = TRUE),
      soporte_previo = .data$fecha - min(.data$fecha) >= 4L,
      anchor_date = lubridate::floor_date(.data$fecha, "month")
    ) |>
    dplyr::ungroup() |>
    # El buffer no entra a sumas mensuales ni a denominadores analiticos.
    dplyr::filter(.data$fecha >= inicio, .data$fecha <= fin)
  maximo_valido <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
  mensual <- continuo |>
    dplyr::group_by(.data$cve_geo, .data$anchor_date) |>
    dplyr::summarise(
      n_dias_esperados = as.integer(lubridate::days_in_month(dplyr::first(.data$anchor_date))),
      n_dias_observados = sum(!is.na(.data$precip_mm_dia)),
      precip_mm_mes = if (all(is.na(.data$precip_mm_dia))) NA_real_ else sum(.data$precip_mm_dia, na.rm = TRUE),
      precip_mm_dia_media = if (all(is.na(.data$precip_mm_dia))) NA_real_ else mean(.data$precip_mm_dia, na.rm = TRUE),
      precip_mm_dia_sd = stats::sd(.data$precip_mm_dia, na.rm = TRUE),
      precip_mm_dia_max = maximo_valido(.data$precip_mm_dia),
      precip_mm_3dias_max = maximo_valido(.data$acumulado_3),
      precip_mm_5dias_max = maximo_valido(.data$acumulado_5),
      dias_lluvia = if (all(is.na(.data$precip_mm_dia))) NA_real_ else sum(.data$precip_mm_dia > umbral_dia_lluvia_mm, na.rm = TRUE),
      n_ventanas_3_validas = sum(!is.na(.data$acumulado_3)),
      n_ventanas_5_validas = sum(!is.na(.data$acumulado_5)),
      ventana_inicial_incompleta = any(!.data$soporte_previo),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      coverage_ratio = .data$n_dias_observados / .data$n_dias_esperados,
      observacion_valida = .data$coverage_ratio == 1,
      prop_dias_lluvia = .data$dias_lluvia / .data$n_dias_esperados,
      unidad = "mm", version_chirps = "3.0", variante_diaria = "rnl"
    )
  medidas <- c(
    "precip_mm_mes", "precip_mm_dia_media", "precip_mm_dia_sd",
    "precip_mm_dia_max", "precip_mm_3dias_max", "precip_mm_5dias_max",
    "dias_lluvia", "prop_dias_lluvia"
  )
  # Conservar el criterio legacy de observabilidad completa; no publicar sumas parciales.
  mensual |>
    dplyr::mutate(dplyr::across(
      dplyr::all_of(medidas),
      ~ dplyr::if_else(.data$observacion_valida, as.numeric(.x), NA_real_)
    )) |>
    dplyr::arrange(.data$cve_geo, .data$anchor_date)
}
