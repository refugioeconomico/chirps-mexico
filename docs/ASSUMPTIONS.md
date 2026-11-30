# Supuestos y restricciones
La evidencia de codigo describe comportamiento, no equivalencia operacional.
Definiciones principales: [diccionario](DICCIONARIO.md).

| ID | Supuesto | Justificacion | Implicacion | Evidencia | Estado |
| --- | --- | --- | --- | --- | --- |
| A01 | MGI 2025, 2478 unidades y hashes exactos | Referencia congelada | Rechazar otra geometria | R/comun.R | Equivalencia real pendiente |
| A02 | CHIRPS v3 final/rnl, 0.05 grados | Identidad seleccionada | No intercambiar variantes | scripts/01_descargar.R | Implementado |
| A03 | Promedio ponderado por area, mm | Agregacion municipal | No es medicion puntual | R/espacial.R | Sinteticas aprobadas |
| A04 | Cero distinto de NA | Ausencia de soporte no es cero | Preservar faltantes | DICCIONARIO.md | Sinteticas aprobadas |
| A05 | Cuatro dias auxiliares | Ventanas 3/5 dias | Excluir buffer de totales | R/mensual.R | Sinteticas aprobadas |
| A06 | Meses completos y cobertura completa | Restriccion implementada | Medidas incompletas como NA | R/mensual.R | Sinteticas aprobadas |
| A07 | Entorno afecta hash sf | Representacion dependiente de versiones | Auditar divergencias | R/comun.R | Restore limpio pendiente |
| A08 | Hashes y manifests concordantes | Integridad y reanudacion | Detener conflictos | R/archivo.R | Fixtures aprobados |
| A09 | Git opcional fuera de repositorios | Portabilidad | Mantener controles internos | R/rutas.R | Enlaces omitidos por permisos |
