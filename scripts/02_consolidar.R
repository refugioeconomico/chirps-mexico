# Auditar los anuales y congelar solo el horizonte analitico; nunca descargar.
consolidar <- function(config_path) {
  cfg <- leer_config(config_path)
  x <- leer_periodo(cfg)
  diario <- x$diario |> dplyr::arrange(.data$cve_geo, .data$fecha) |> as.data.frame()
  path <- file.path(cfg$output_dir, "derivados", paste0("municipio_dia_", cfg$inicio, "_", cfg$fin, ".parquet"))
  manifest <- list(identidad = c(x$identidad, list(inicio = cfg$inicio, fin = cfg$fin, insumos = x$hashes)),
                   filas = nrow(diario), fechas = length(unique(diario$fecha)),
                   municipios = length(unique(diario$cve_geo)), na = sum(is.na(diario$precip_mm_dia)))
  publicar_nuevo(path, function(p) arrow::write_parquet(diario, p, compression = "zstd"),
    function(p) stopifnot(identical(as.data.frame(arrow::read_parquet(p)), diario)), manifest)
  message("Consolidado validado: ", nrow(diario), " filas.")
}
if (sys.nframe() == 0L) {
  source("R/comun.R"); cargar_helpers()
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1L) stop("Uso: Rscript scripts/02_consolidar.R config/local.json")
  consolidar(args[1])
}
