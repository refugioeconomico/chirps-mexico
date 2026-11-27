# Contratos y limites cientificos

Diario: `cve_geo` (texto de cinco digitos), `fecha` (Date),
`precip_mm_dia` (mm, no negativo o NA). Llave municipio-fecha unica.
El cero es fisico; NA significa dato faltante o falta de soporte valido.

Mensual: llave `cve_geo + anchor_date`, primer dia del mes.
- `precip_mm_mes`: suma de dias del mes.
- `precip_mm_dia_media`, `precip_mm_dia_sd`: media y desviacion muestral.
- `precip_mm_dia_max`: maximo diario municipal.
- `precip_mm_3dias_max`, `precip_mm_5dias_max`: maximos de acumulados
  completos cuya fecha final pertenece al mes; las ventanas cruzan meses.
- `dias_lluvia`: dias con precipitacion mayor que cero; `prop_dias_lluvia`:
  su proporcion respecto a los dias esperados.
- `n_dias_esperados`, `n_dias_observados`, `coverage_ratio`: calendario,
  dias no NA y cociente. `observacion_valida`: cobertura igual a uno.
- `n_ventanas_3_validas`, `n_ventanas_5_validas`: ventanas sin NA.
- `ventana_inicial_incompleta`: ausencia de cuatro dias de soporte temporal;
  no sustituye los conteos de ventanas validas.
- `unidad`, `version_chirps`, `variante_diaria`: mm, 3.0, rnl.

Las medidas mensuales se publican como NA si la cobertura diaria no es
completa; no se imputan ceros. El promedio espacial usa exactextractr
weighted_mean con weights=area. Se transforman poligonos, nunca el raster.
Representa precipitacion media municipal, no inundacion, dano ni desastre.
El producto diario rnl desagrega pentadas mediante ERA5; no equivale a una
medicion puntual ni garantiza una ventana horaria local uniforme.
