# Mapa del repositorio
Mantenimiento manual al cambiar estructura o entradas.
```text
/
|-- README.md, MAPA_DEL_REPO.md, CHANGELOG.md, renv.lock
|-- config/
|   |-- ejemplo.json
|   `-- geografia_mgi2025.json
|-- R/
|   `-- comun.R, rutas.R, descarga.R, espacial.R, archivo.R, mensual.R
|-- scripts/
|   `-- 01_descargar.R, 02_consolidar.R, 03_mensual.R
|-- tests/
|   |-- run_tests.R
|   `-- test_config.R, test_rutas.R, test_descarga.R, test_mensual.R,
|       test_espacial.R, test_espacial_archivo.R
|-- docs/
|   `-- documentos tecnicos y memoria manual
`-- .github/workflows/tests.yml
```
R contiene helpers; scripts contiene descarga, consolidacion y mensual;
tests usa fixtures sin descargas; config conserva ejemplo y referencia.
Entradas manuales: geometria exacta y config/local.json. Salidas bajo output_dir:
anuales Parquet, diario consolidado, mensual RDS y manifests.
Se versionan codigo, pruebas, referencias y documentos. Datos, output/,
config/local.json y bibliotecas locales se excluyen mediante .gitignore.
Usuarios: [inicio](README.md), [diccionario](docs/DICCIONARIO.md).
Desarrolladores: [guia](docs/DESARROLLO.md), [validacion](docs/VALIDACION.md).
Memoria: [supuestos](docs/ASSUMPTIONS.md), [evolucion](docs/CHANGELOG_NARRATIVO.md),
[commits](docs/COMMIT_LEDGER.md), [convenciones](docs/CONVENCIONES.md),
[decisiones](docs/DECISION_LOG.md), [diario](docs/DIARIO_INVESTIGACION.md),
[publicaciones](docs/DIARIO_PAPER.md), [pendientes](docs/OPEN_QUESTIONS.md).
