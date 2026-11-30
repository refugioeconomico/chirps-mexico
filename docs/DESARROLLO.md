# Desarrollo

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
