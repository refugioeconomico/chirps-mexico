# Ventanas continuas; el buffer nunca participa en los agregados mensuales.
mensual <- function(config_path) {
  cfg <- leer_config(config_path)
  x <- leer_periodo(cfg)
  panel <- derivar_mensual_v3(x$diario, buffer = x$buffer)
  meses <- length(seq(as.Date(cfg$inicio), as.Date(cfg$fin), by = "month"))
  stopifnot(nrow(panel) == 2478L * meses, !anyDuplicated(panel[c("cve_geo", "anchor_date")]),
            !any(panel$ventana_inicial_incompleta))
  completos <- panel$n_ventanas_5_validas == panel$n_dias_esperados &
    panel$n_ventanas_3_validas == panel$n_dias_esperados
  stopifnot(all(panel$precip_mm_5dias_max[completos] >= panel$precip_mm_3dias_max[completos], na.rm = TRUE),
            all(panel$precip_mm_3dias_max[completos] >= panel$precip_mm_dia_max[completos], na.rm = TRUE))
  path <- file.path(cfg$output_dir, "derivados", paste0("municipio_mes_", cfg$inicio, "_", cfg$fin, ".rds"))
  manifest <- list(identidad = c(x$identidad, list(inicio = cfg$inicio, fin = cfg$fin, insumos = x$hashes)),
    filas = nrow(panel), meses = meses, buffer_inicio = as.character(as.Date(cfg$inicio) - 4L),
    buffer_fin = as.character(as.Date(cfg$inicio) - 1L), regla_lluvia = "> 0 mm", coverage_minima = 1)
  publicar_nuevo(path, function(p) saveRDS(panel, p, compress = "xz"),
                 function(p) stopifnot(identical(readRDS(p), panel)), manifest)
  message("Mensual validado: ", nrow(panel), " filas.")
}
if (sys.nframe() == 0L) {
  source("R/comun.R"); cargar_helpers()
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1L) stop("Uso: Rscript scripts/03_mensual.R config/local.json")
  mensual(args[1])
}
