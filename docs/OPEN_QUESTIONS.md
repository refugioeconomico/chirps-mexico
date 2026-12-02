# Preguntas abiertas

| ID | Fecha | Pregunta | Categoria | Prioridad | Evidencia requerida | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| Q01 | 2026-11-30 | Restore limpio funciona? | Reproducibilidad | Alta | Log y suite en entorno limpio | Pendiente |
| Q02 | 2026-11-30 | ZIP sin Git funciona operacionalmente? | Portabilidad | Alta | Piloto; fixtures aprobados | Parcial |
| Q03 | 2026-11-30 | sf candidato conserva geometria? | Datos | Alta | Hashes originales concordantes | Pendiente |
| Q04 | 2026-11-30 | Piloto completo valido? | Validacion | Alta | Productos reales verificados | Pendiente |
| Q05 | 2026-11-30 | Coincide con antecedentes? | Metodologia | Alta | Contraste numerico | Pendiente |
| Q06 | 2026-11-30 | Integridad y reanudacion real? | Infraestructura | Alta | Interrupcion controlada; fixtures aprobados | Parcial |
| Q07 | 2026-11-30 | Enlaces con permisos adecuados? | Portabilidad | Media | Dos casos omitidos | Pendiente |
| Q08 | 2026-11-30 | Licencia y acceso geografico resueltos? | Publicacion | Alta | Condiciones verificadas | Pendiente |
| Q09 | 2026-11-30 | Remoto privado? | Publicacion | Alta | Metadatos autorizados; consulta 404 | No verificado |
| Q10 | 2026-11-30 | CI y otras plataformas pasan? | Infraestructura | Media | Ejecuciones identificables | Pendiente |
| Q11 | 2026-11-30 | Publicacion estable admisible? | Publicacion | Alta | Cierre de validaciones y distribucion | Pendiente |

Cerrar solo con evidencia. Estado tecnico principal: [validacion](VALIDACION.md).

Actualizacion 2026-12-01: Q02/Q04 cuentan con piloto anterior reportado por el
autor (enero 2025, ZIP sin Git). Falta repetirlo con el nuevo ejecutor y auditar
equivalencia. FTP no validado por acceso denegado al directorio; HTTPS minimo
comprobado. Q10 sigue pendiente: consulta remota devolvio 404. Q01 incluye curl.
