# Diario de desarrollo y validacion

Nombre conservado por el estandar; no es un diario de estimacion causal.
[Validacion](VALIDACION.md) concentra resultados y entornos.

Antecedentes: 2026-11-27 (a43549d), pruebas iniciales y bloqueo bit.dll.
2026-11-29 (82c3fde), suite completa con versiones originales; dos enlaces
omitidos. Los binarios candidatos reportados por el usuario son evidencia aparte.

## 2026-11-30
Objetivo: normalizacion y atribucion. Rama main, base 82c3fde.
Archivos: README, mapa, changelog, procedencia, validacion, desarrollo y
ocho documentos de memoria. Commit: consultar COMMIT_LEDGER.md.
Decision: un documento principal por tema. Pruebas: enlaces y diff;
sin nuevas corridas R. Producto: paquete documental.
Problema: consulta de metadatos GitHub devolvio 404, privacidad no verificada.
Pendientes: OPEN_QUESTIONS.md. Riesgo: confundir fixtures con evidencia real.
Implicacion: prepublicacion documental; sin push, tags o releases.

## 2026-12-01
Objetivo: transporte explicito y consumo responsable, sobre main/base bb468c0.
R/descarga.R centraliza URLs, pausas y reintentos; el productor conserva su flujo
de publicacion y cache. curl 8.2.0 es la unica dependencia nueva; chirps evaluado,
no incorporado. Suite completa aprobada. Pruebas manuales separadas: HTTPS OK,
FTP acceso denegado al directorio. GitHub Actions no verificable (404).
El piloto enero 2025 es evidencia reportada por el autor con codigo anterior.
No se modifica metodologia ni se acepta automaticamente la firma anterior.
Notas alpha.1 preparadas; release no publicado. Evidencia y pendientes en VALIDACION.md.
Commit de esta intervencion identificable por el mensaje
`refactor: align CHIRPS downloads with UCSB distribution guidelines`.

## Plantilla de futuras entradas
Fecha; objetivo; rama/commits; archivos; decisiones/justificacion; pruebas;
resultados; productos; problemas; pendientes; riesgos/limitaciones;
implicaciones para publicacion. Distinguir evidencia propia y reportada.
