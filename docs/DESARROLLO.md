# Desarrollo

Consultar [convenciones](CONVENCIONES.md) y [mapa manual](../MAPA_DEL_REPO.md).
Actualizar el mapa cuando cambie la estructura. La memoria se organiza en
[supuestos](ASSUMPTIONS.md), [decisiones](DECISION_LOG.md),
[evolucion](CHANGELOG_NARRATIVO.md), [ledger](COMMIT_LEDGER.md),
[diario](DIARIO_INVESTIGACION.md), [publicaciones](DIARIO_PAPER.md) y
[preguntas abiertas](OPEN_QUESTIONS.md). VALIDACION.md concentra evidencia
tecnica; no duplicar resultados ni declarar pruebas pendientes como realizadas.

Desde la raiz, con dependencias activadas: source('tests/run_tests.R').
Registrar sessionInfo() y versiones con los resultados. Los fixtures no
descargan datos. test_rutas incluye worktree real; enlaces no permitidos se
registran SKIP. test_config usa carpeta temporal con espacios, sin .git ni Git.
El archivo municipal vacio de ese fixture no prueba equivalencia geografica.

El remoto configurado es https://github.com/refugioeconomico/chirps-mexico.git.
Esta preparacion no crea tags ni publica cambios. El workflow CI requiere
validacion independiente. No modificar formulas ni hashes para pasar pruebas.

Antes de estable: entorno limpio restaurado, piloto completo, equivalencia
municipal, contraste con antecedentes y licencia/condiciones de distribucion.
