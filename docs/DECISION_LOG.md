# Decisiones
Fecha de registro, no fecha original inferida. Alternativas y fundamentos
historicos no recuperados se indican como no documentados.

| Fecha | ID | Decision | Justificacion | Alternativas | Implicacion | Evidencia | Estado |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-11-30 | D01 | Independizar y atribuir origen a Ocampo Palacios | Encargo del autor | No documentadas | Autonomia del producto | PROCEDENCIA_Y_USO.md | Confirmada |
| 2026-11-30 | D02 | Conservar v3 final/rnl y MGI 2025 | Identidad implementada; fundamento historico completo no recuperado | No reconstruidas | No intercambiar fuentes | config/, R/comun.R | Piloto pendiente |
| 2026-11-30 | D03 | Ponderar por area | Comportamiento documentado | No documentadas | Media municipal | DICCIONARIO.md | Implementada |
| 2026-11-30 | D04 | Parquet ZSTD, hashes y manifests | Integridad y reanudacion | No documentadas | Verificar pares de archivos | R/archivo.R | Fixtures aprobados |
| 2026-11-30 | D05 | Buffer cuatro dias | Ventanas 3/5 dias | No documentadas | Excluir soporte del periodo | R/mensual.R | Fixtures aprobados |
| 2026-11-30 | D06 | Git opcional | Fallo Windows reportado | Exigir Git descartado por encargo | ZIP y destinos externos | 82c3fde | Implementada |
| 2026-11-30 | D07 | Conservar lockfile | Equivalencia no demostrada | Actualizacion inmediata descartada | Restore y piloto pendientes | VALIDACION.md | Vigente |
| 2026-11-30 | D08 | Separar codigo, datos y config local | Portabilidad | No documentadas | Insumos fuera de Git | .gitignore | Vigente |
| 2026-12-01 | D09 | FTP explicito; omision conserva HTTPS | Recomendacion CHC y compatibilidad | Fallback descartado | FTP pendiente por acceso denegado | VALIDACION.md | Implementada |
| 2026-12-01 | D10 | Pausa REC 2+U(0,1), tres intentos y Retry-After | Consumo responsable por IP | Paralelismo descartado | Bloqueo detiene, esperar horas | R/descarga.R | Fixtures aprobados |
| 2026-12-01 | D11 | Agregar solo curl 8.2.0 | Estados y cabeceras, FTP pasivo a disco | chirps evaluado, no agregado | Nuevas firmas; destino nuevo | PROCEDENCIA_Y_USO.md | Restore limpio pendiente |

D07 conserva versiones espaciales; D11 agrega transporte sin actualizar sf/arrow/stringi.
