# Transporte secuencial; no descargas al cargar el archivo.
chirps_download_base <- function(usar_ftp = FALSE) {
  if (!is.logical(usar_ftp) || length(usar_ftp) != 1L || is.na(usar_ftp))
    stop("usar_ftp debe ser un booleano.")
  paste0(if (usar_ftp) "ftp://ftp.chc.ucsb.edu/pub/org/chc/" else
    "https://data.chc.ucsb.edu/", "products/CHIRPS/v3.0/daily/final/rnl/")
}

chirps_download_url <- function(date, usar_ftp = FALSE) {
  date <- as.Date(date)
  stopifnot(length(date) == 1L, !is.na(date))
  paste0(chirps_download_base(usar_ftp), format(date, "%Y"),
    "/chirps-v3.0.rnl.", format(date, "%Y.%m.%d"), ".tif")
}

chirps_retry_after <- function(headers, now = Sys.time()) {
  if (is.raw(headers)) headers <- rawToChar(headers)
  lines <- strsplit(paste(headers, collapse = "\n"), "\r?\n")[[1]]
  values <- sub("^[^:]+:\\s*", "", grep("^Retry-After:", lines,
    value = TRUE, ignore.case = TRUE))
  if (!length(values)) return(0)
  value <- trimws(tail(values, 1))
  if (grepl("^[0-9]+$", value)) return(as.numeric(value))
  old <- Sys.getlocale("LC_TIME")
  on.exit(suppressWarnings(Sys.setlocale("LC_TIME", old)))
  suppressWarnings(Sys.setlocale("LC_TIME", "C"))
  when <- as.POSIXct(strptime(value, "%a, %d %b %Y %H:%M:%S GMT", tz = "GMT"))
  if (is.na(when)) 0 else max(0, as.numeric(difftime(when, now, units = "secs")))
}

chirps_fetch <- function(url, path) {
  handle <- curl::new_handle(followlocation = FALSE, failonerror = FALSE,
    timeout = 900, connecttimeout = 30, ftp_use_epsv = TRUE,
    ssl_verifypeer = TRUE, ssl_verifyhost = 2L)
  curl::curl_fetch_disk(url, path, handle = handle)
}

chirps_transfer <- function(url, path, fetch = chirps_fetch, sleep = Sys.sleep,
                            jitter = function() runif(1, 0, 1), now = Sys.time,
                            progress = function(attempt) NULL) {
  wait <- 0
  for (attempt in 1:3) {
    sleep(max(2 + jitter(), wait))
    progress(attempt)
    # path es exclusivamente el temporal del publicador, nunca el destino final.
    if (file.exists(path) && !file.remove(path)) stop("No se pudo limpiar temporal.")
    result <- tryCatch(fetch(url, path), error = identity)
    transient <- FALSE
    status <- NA_integer_
    if (inherits(result, "error")) {
      transient <- any(class(result) %in% c("curl_error_couldnt_resolve_host",
        "curl_error_couldnt_connect", "curl_error_operation_timedout",
        "curl_error_partial_file", "curl_error_recv_error", "curl_error_send_error"))
      detail <- conditionMessage(result)
      wait <- 0
    } else {
      status <- result$status_code
      http <- startsWith(url, "https://")
      if ((http && status == 200L) || (!http && status %in% c(226L, 250L))) return(invisible(path))
      detail <- paste("estado", status)
      transient <- if (http) status %in% c(408L, 429L, 500L, 502L, 503L, 504L) else
        status >= 400L && status < 500L
      wait <- if (http) chirps_retry_after(result$headers, now()) else 0
      if (wait > 900) stop("Retry-After exige esperar ", wait,
        " segundos. Reanude despues de ese plazo; no cambie protocolo para evitar el bloqueo.")
    }
    if (!transient || attempt == 3L) {
      if (!is.na(status) && status %in% c(403L, 429L))
        stop("Servidor bloqueado: ", detail, ". Espere varias horas antes de reanudar; revise el trafico de su IP compartida.")
      stop("Descarga detenida: ", detail, ". Revise la red y el protocolo configurado: ", url)
    }
  }
}
