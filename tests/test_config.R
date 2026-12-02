local({
  e <- new.env(parent = globalenv())
  source('R/comun.R', local = e)
  source('R/espacial.R', local = e)
  source('R/rutas.R', local = e)
  tmp <- tempfile('chirps ZIP config '); dir.create(tmp)
  old <- getwd()
  on.exit({setwd(old); unlink(tmp, recursive = TRUE)})
  setwd(tmp)
  e$Sys.which <- function(...) ''
  check <- function(expr, pattern) {
    err <- tryCatch({force(expr); NULL}, error = identity)
    stopifnot(inherits(err, 'error'), grepl(pattern, conditionMessage(err)))
  }
  check(e$leer_config('missing.json'), 'No existe la configuracion')
  writeLines('{', 'bad.json'); check(e$leer_config('bad.json'), 'JSON invalido')
  cfg <- list(inicio='2015-01-01', fin='2015-01-31', municipios_path='mun.shp', output_dir='output')
  save <- function(x) jsonlite::write_json(x, 'local.json', auto_unbox=TRUE)
  save(cfg); check(e$leer_config('local.json'), 'municipios_path')
  file.create('mun.shp') # Solo valida configuracion, nunca equivalencia geografica.
  stopifnot(grepl('/output$', e$leer_config('local.json')$output_dir))
  stopifnot(identical(e$leer_config('local.json')$usar_ftp, FALSE))
  for (value in c(TRUE, FALSE)) {
    good <- cfg; good$usar_ftp <- value; save(good)
    stopifnot(identical(e$leer_config('local.json')$usar_ftp, value))
  }
  for (value in list('true', 1, NA, c(TRUE, FALSE))) {
    bad <- cfg; bad$usar_ftp <- value; save(bad)
    check(e$leer_config('local.json'), 'usar_ftp')
  }
  for (field in names(cfg)) {
    bad <- cfg; bad[[field]] <- NULL; save(bad)
    check(e$leer_config('local.json'), 'Falta o es invalido')
  }
  bad <- cfg; bad$inicio <- 'no-fecha'; save(bad)
  check(e$leer_config('local.json'), 'Fechas invalidas')
  bad <- cfg; bad$fin <- '2015-01-30'; save(bad)
  check(e$leer_config('local.json'), 'meses completos')
  bad <- cfg; bad$inicio <- '2015-02-01'; save(bad)
  check(e$leer_config('local.json'), 'Periodo invalido')
  cat('OK: configuracion ZIP sin Git, mensajes y restricciones.\n')
})
