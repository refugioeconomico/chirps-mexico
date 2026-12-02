# Cambios

## Notas propuestas v0.1.0-alpha.1 - 2026-12-01 (sin publicar)

- URLs centralizadas; seleccion FTP pasivo/HTTPS explicita y HTTPS si se omite.
- Transferencias secuenciales con pausas, Retry-After y reintentos acotados;
  parada ante bloqueos, sin fallback. Se agrega curl 8.2.0.
- Suite sintetica completa aprobada; HTTPS minimo comprobado. FTP no validado:
  el servidor denego acceso al directorio. CI remota no verificable (404).
- Piloto anterior de enero 2025 reportado por el autor, no repetido aqui.
- Indicadores, integridad y hashes municipales conservados. Usar nuevo destino
  por cambio de firma. No se incluyen datos ni se publica release/tag.
- Antes de publicar: aprobar limitaciones, restore limpio, nuevo piloto,
  equivalencia municipal, contraste historico, CI y derechos de distribucion.

## Normalizacion documental - 2026-11-30

- README integrado sin duplicar instrucciones; mapa manual y ocho documentos
  de memoria Refugio Economico.
- Atribucion al proyecto de Sebastian Ocampo Palacios (2026, WiP), separada
  de las fuentes CHIRPS e INEGI.
- Cronologia de validaciones, entornos y pendientes vinculada por referencias.
- Sin cambios funcionales, dependencias, hashes, descargas ni publicacion.

## v0.1.0-alpha.1 - preparacion local, 2026-11-29

- Identidad CHIRPS Mexico, producto de Refugio Economico, e inicio de usuario.
- Git opcional para ZIP y destinos externos; controles internos preservados.
- Errores accionables de JSON, campos, fechas y rutas.
- Pruebas de configuracion y worktree real, sin descargas.
- Lockfile conservado hasta validar operacionalmente binarios candidatos.
- Metodologia y hashes municipales intactos. Cambia la firma de codigo:
  usar destino nuevo para outputs de esta version.

No es una release publicada ni certificacion de resultados reales.
