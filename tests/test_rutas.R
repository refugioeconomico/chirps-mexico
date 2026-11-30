local({
  e <- new.env(parent = globalenv())
  source('R/rutas.R', local = e)
  tmp <- tempfile('chirps rutas ')
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE))
  zip <- file.path(tmp, 'zip'); dir.create(zip)
  git <- Sys.which('git')
  e$Sys.which <- function(...) ''
  check <- function(expr, pattern) {
    err <- tryCatch({force(expr); NULL}, error = identity)
    stopifnot(inherits(err, 'error'), grepl(pattern, conditionMessage(err)))
  }
  stopifnot(grepl('new/sub$', e$chirps_archive_path('new/sub', zip)))
  repo <- file.path(tmp, 'repo'); dir.create(repo)
  dir.create(file.path(repo, '.git'))
  check(e$chirps_archive_path('data', repo), 'externo')
  stopifnot(identical(e$chirps_archive_path(zip, repo), as.character(fs::path_real(zip))))
  wt <- file.path(tmp, 'worktree'); dir.create(wt)
  writeLines('gitdir: missing', file.path(wt, '.git'))
  check(e$chirps_archive_path('data', wt), 'externo')
  check(e$chirps_archive_path(repo, zip), 'externo')
  file.create(file.path(zip, 'file'))
  check(e$chirps_archive_path('file', zip), 'directorio')
  if (nzchar(git)) {
    rm('Sys.which', envir = e)
    run <- function(args) {
      status <- system2(git, c('-C', shQuote(repo), args), stdout = FALSE, stderr = FALSE)
      stopifnot(status == 0L)
    }
    run('init')
    writeLines('data/', file.path(repo, '.gitignore'))
    stopifnot(grepl('/data/new$', e$chirps_archive_path('data/new', repo)))
    check(e$chirps_archive_path('other', repo), 'ignorada')
    dir.create(file.path(repo, 'data'))
    writeLines('fixture', file.path(repo, 'data', 'tracked'))
    run(c('add', '-f', 'data/tracked'))
    check(e$chirps_archive_path('data', repo), 'versionados')
    check(e$chirps_archive_path('data', wt), 'consulta Git')
    stopifnot(grepl('/new$', e$chirps_archive_path('new', zip)))
    e$system2 <- function(...) structure('synthetic failure', status = 128L)
    check(e$chirps_archive_path('data', repo), 'consulta Git')
    rm('system2', envir = e)
    run(c('add', '.gitignore'))
    run(c('-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.invalid',
          'commit', '-m', 'fixture'))
    real_wt <- file.path(tmp, 'real worktree')
    run(c('worktree', 'add', '--detach', shQuote(real_wt)))
    stopifnot(file.exists(file.path(real_wt, '.git')),
              grepl('/data/new$', e$chirps_archive_path('data/new', real_wt)))
    check(e$chirps_archive_path('other', real_wt), 'ignorada')
    e$Sys.which <- function(...) ''
    check(e$chirps_archive_path('data/new', real_wt), 'externo')
    rm('Sys.which', envir = e)
  } else cat('SKIP: casos con Git real (no disponible).\n')
  e$Sys.which <- function(...) ''
  inward <- file.path(zip, 'inward')
  outward <- file.path(repo, 'outward')
  if (isTRUE(suppressWarnings(file.symlink(repo, inward)))) {
    check(e$chirps_archive_path(file.path(inward, 'new'), zip), 'externo')
    unlink(inward)
  } else cat('SKIP: enlace hacia repositorio no permitido.\n')
  if (isTRUE(suppressWarnings(file.symlink(zip, outward)))) {
    stopifnot(grepl('/zip/new$', e$chirps_archive_path(file.path(outward, 'new'), repo)))
    unlink(outward)
  } else cat('SKIP: enlace externo no permitido.\n')
  cat('OK: rutas ZIP, Git opcional, destinos y consultas.\n')
})
