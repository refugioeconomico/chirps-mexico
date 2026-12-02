local({
  source('R/descarga.R', local = TRUE)
  source('R/archivo.R', local = TRUE)
  tmp <- tempfile('transporte '); dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE))
  path <- file.path(tmp, 'test.tif')
  https <- chirps_download_url('2025-01-01')
  ftp <- chirps_download_url('2024-12-28', TRUE)
  stopifnot(identical(https, paste0('https://data.chc.ucsb.edu/products/',
    'CHIRPS/v3.0/daily/final/rnl/2025/chirps-v3.0.rnl.2025.01.01.tif')),
    identical(ftp, paste0('ftp://ftp.chc.ucsb.edu/pub/org/chc/products/',
    'CHIRPS/v3.0/daily/final/rnl/2024/chirps-v3.0.rnl.2024.12.28.tif')))
  check <- function(expr, pattern) {
    err <- tryCatch({force(expr); NULL}, error = identity)
    stopifnot(inherits(err, 'error'), grepl(pattern, conditionMessage(err)))
  }
  check(chirps_download_base('true'), 'booleano')
  clock <- as.POSIXct('2025-01-01 00:00:00', tz='GMT')
  stopifnot(chirps_retry_after('Retry-After: 7', clock) == 7,
    chirps_retry_after('retry-after: Wed, 01 Jan 2025 00:00:12 GMT', clock) == 12,
    chirps_retry_after('Retry-After: invalid', clock) == 0)
  calls <- 0L; waits <- numeric(); urls <- character()
  run <- function(statuses, header='', url=https) {
    calls <<- 0L; waits <<- numeric(); urls <<- character()
    chirps_transfer(url, path, jitter=function() .5,
      sleep=function(x) waits <<- c(waits, x), now=function() clock,
      fetch=function(u, p) {
        stopifnot(!file.exists(p))
        calls <<- calls + 1L; urls <<- c(urls, u)
        writeLines('fixture', p)
        value <- statuses[[calls]]
        if (inherits(value, 'error')) stop(value)
        list(status_code=value, headers=header)
      })
  }
  run(list(200L)); stopifnot(calls == 1L, identical(waits, 2.5))
  run(list(226L), url=ftp); stopifnot(calls == 1L, identical(urls, ftp))
  run(list(429L, 200L), 'Retry-After: 7')
  stopifnot(calls == 2L, identical(waits, c(2.5, 7)), all(urls == https))
  run(list(503L, 200L), 'Retry-After: Wed, 01 Jan 2025 00:00:12 GMT')
  stopifnot(identical(waits, c(2.5, 12)))
  check(run(list(429L, 429L, 429L)), 'varias horas')
  stopifnot(calls == 3L, all(waits >= 2), all(urls == https))
  check(run(list(403L)), 'IP compartida'); stopifnot(calls == 1L)
  check(run(list(404L)), 'detenida'); stopifnot(calls == 1L)
  check(run(list(302L)), 'detenida'); stopifnot(calls == 1L)
  check(run(list(429L), 'Retry-After: 3600'), '3600'); stopifnot(calls == 1L)
  transient <- structure(list(message='timeout', call=NULL),
    class=c('curl_error_operation_timedout', 'error', 'condition'))
  run(list(transient, 200L)); stopifnot(calls == 2L)
  check(run(list(simpleError('certificate'))), 'certificate'); stopifnot(calls == 1L)
  run(list(425L, 226L), url=ftp); stopifnot(calls == 2L, all(urls == ftp))
  # Mismo publicador y guardia usados por el productor: cero red al reutilizar.
  final <- file.path(tmp, 'validado.tif'); id <- list(producto='fixture')
  requests <- 0L
  obtain <- function() {
    if (is.null(chirps_archive_existing(final, id))) {
      chirps_archive_publish(final, function(p) {
        chirps_transfer(https, p, sleep=function(x) NULL, jitter=function() 0,
          fetch=function(u, f) {
            requests <<- requests + 1L; writeLines('fixture', f)
            list(status_code=200L, headers='')
          })
      }, function(p) stopifnot(readLines(p) == 'fixture'), list(identidad=id))
    }
  }
  obtain(); obtain(); stopifnot(requests == 1L)
  writeLines('corrupto', final)
  check(obtain(), 'incompatibles'); stopifnot(requests == 1L)
  check(chirps_archive_publish(file.path(tmp, 'fallo.tif'), function(p) {
    writeLines('parcial', p); stop('fallo simulado')
  }, function(p) NULL, list(identidad=id)), 'fallo simulado')
  stopifnot(!any(grepl('^\\.chirps-', list.files(tmp, all.files=TRUE))))
  cat('OK: URLs, protocolos, pausas, Retry-After, reintentos, bloqueo, integridad y reutilizacion sin red.\n')
})
