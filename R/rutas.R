chirps_archive_path <- function(path, project_root) {
  # Resolver ancestros existentes evita aceptar un enlace hacia el repositorio.
  path <- as.character(fs::path_abs(path, start = project_root))
  parent <- path; suffix <- character()
  while (!dir.exists(parent)) {
    if (file.exists(parent)) stop('Destino diario no es directorio: ', parent)
    suffix <- c(basename(parent), suffix)
    next_parent <- dirname(parent)
    if (next_parent == parent) stop('No existe la unidad del archivo diario.')
    parent <- next_parent
  }
  path <- as.character(fs::path_real(parent))
  for (part in suffix) path <- file.path(path, part)
  path <- gsub('\\', '/', path, fixed = TRUE)
  # Exigir Git disponible impide escribir sin poder verificar la exclusion.
  root <- suppressWarnings(system2('git', c('-C', shQuote(project_root),
    'rev-parse', '--show-toplevel'), stdout = TRUE, stderr = TRUE))
  if (!length(root) || !is.null(attr(root, 'status'))) stop('No se pudo localizar el repositorio.')
  root <- normalizePath(root[1], winslash = '/', mustWork = TRUE)
  inside <- tolower(path) == tolower(root) || startsWith(tolower(path), paste0(tolower(root), '/'))
  if (inside) {
    probe <- file.path(path, 'chirps_archive_probe')
    status <- suppressWarnings(system2('git', c('-C', shQuote(root), 'check-ignore',
      '--quiet', '--', shQuote(probe)), stdout = FALSE, stderr = FALSE))
    if (status != 0L) stop('La ruta diaria dentro del repositorio debe estar ignorada: ', path)
    tracked <- system2('git', c('-C', shQuote(root), 'ls-files', '--', shQuote(path)), stdout = TRUE)
    if (length(tracked)) stop('La ruta diaria contiene archivos versionados: ', path)
  }
  path
}
