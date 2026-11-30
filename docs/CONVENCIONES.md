# Convenciones

main es base estable documental, no certificacion operacional. Usar
codex/docs-*, codex/fix-*, codex/feature-*, codex/data-* o codex/validation-*
segun finalidad. Esta sesion trabaja sobre main por instruccion del autor.
Commits coherentes: docs: o fix:, sin hashes autorreferenciales.
v0.1.0-alpha.1 es preliminar; no implica crear tags o releases.

Conservar R/ para helpers, scripts/ para entradas numeradas, config/ para
ejemplo y referencia. local.json, datos y bibliotecas no se versionan.
Outputs y manifiestos mantienen contratos del diccionario; nunca ajustar
hashes para saltar incompatibilidades. Cambiar codigo altera firma_codigo.

Documentacion tecnica explica funcionamiento; memoria registra evidencia y
decisiones. Mantener mapa manual y enlaces al cambiar estructura.
VALIDACION.md concentra pruebas; OPEN_QUESTIONS.md sus criterios de cierre.
Los nombres DIARIO_INVESTIGACION y DIARIO_PAPER se preservan por estandar,
sin crear investigaciones ni manuscritos.
