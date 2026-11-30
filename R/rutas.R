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
  repos <- function(start) {
    found <- character()
    repeat {
      if (file.exists(file.path(start, '.git')) || dir.exists(file.path(start, '.git'))) {
        found <- c(found, start)
      }
      next_dir <- dirname(start)
      if (next_dir == start) break
      start <- next_dir
    }
    found
  }
  roots <- unique(c(repos(as.character(fs::path_real(project_root))),
                    repos(as.character(fs::path_real(parent)))))
  git <- Sys.which('git')
  fold <- function(x) if (.Platform$OS.type == 'windows') tolower(x) else x
  for (root in roots) {
    root <- gsub('\\', '/', root, fixed = TRUE)
    inside <- fold(path) == fold(root) || startsWith(fold(path), paste0(fold(root), '/'))
    if (!inside) next
    if (!nzchar(git)) stop('Git no disponible: use un destino externo al repositorio: ', root)
    query <- function(args) {
      result <- suppressWarnings(system2(git, c('-C', shQuote(root), args),
                                        stdout = TRUE, stderr = TRUE))
      if (!is.null(attr(result, 'status')) && attr(result, 'status') != 0L) {
        stop('Fallo la consulta Git: ', paste(result, collapse = '\n'))
      }
      result
    }
    query(c('rev-parse', '--show-toplevel'))
    probe <- file.path(path, 'chirps_archive_probe')
    status <- suppressWarnings(system2(git, c('-C', shQuote(root), 'check-ignore',
      '--quiet', '--', shQuote(probe)), stdout = FALSE, stderr = FALSE))
    if (!status %in% c(0L, 1L)) stop('Fallo la consulta Git check-ignore: ', root)
    if (status != 0L) stop('La ruta diaria dentro del repositorio debe estar ignorada: ', path)
    tracked <- query(c('ls-files', '--', shQuote(paste0(':(literal)', path))))
    if (length(tracked)) stop('La ruta diaria contiene archivos versionados: ', path)
  }
  path
}
