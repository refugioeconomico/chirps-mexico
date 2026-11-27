# Solo datos sinteticos: no toca archivos factuales ni necesita Arrow.
source("R/mensual.R")
error <- function(x) stopifnot(inherits(try(force(x), silent = TRUE), "try-error"))
fechas <- seq(as.Date("2015-01-01"), as.Date("2015-02-28"), by = "day")
x <- data.frame(cve_geo = "01001", fecha = fechas, precip_mm_dia = 0)
x$precip_mm_dia[1] <- 5
b <- data.frame(cve_geo = "01001", fecha = seq(as.Date("2014-12-28"), as.Date("2014-12-31"), by = "day"),
                precip_mm_dia = c(1, 2, 3, 4))
antes <- derivar_mensual_v3(x)
despues <- derivar_mensual_v3(x, buffer = b)
stopifnot(nrow(despues) == 2L, despues$precip_mm_mes[1] == 5,
          despues$precip_mm_3dias_max[1] == 12, despues$precip_mm_5dias_max[1] == 15,
          despues$n_ventanas_3_validas[1] == 31L, despues$n_ventanas_5_validas[1] == 31L,
          !any(despues$ventana_inicial_incompleta), identical(antes[2, ], despues[2, ]))
error(derivar_mensual_v3(x, buffer = b[-1, ]))
error(derivar_mensual_v3(x, buffer = rbind(b, b[1, ])))
bad <- b; bad$cve_geo <- "01002"
error(derivar_mensual_v3(x, buffer = bad))
for (valor in c(-1, Inf)) {
  bad <- b; bad$precip_mm_dia[1] <- valor
  error(derivar_mensual_v3(x, buffer = bad))
}
b$precip_mm_dia[4] <- NA_real_
na <- derivar_mensual_v3(x, buffer = b)
stopifnot(na$n_ventanas_3_validas[1] == 29L, na$n_ventanas_5_validas[1] == 27L)
x$precip_mm_dia <- NA_real_
stopifnot(all(is.na(derivar_mensual_v3(x, buffer = b)$precip_mm_mes)))
x$precip_mm_dia <- 0; b$precip_mm_dia <- 0
stopifnot(all(derivar_mensual_v3(x, buffer = b)$precip_mm_5dias_max == 0))
cat("OK: buffer, cruce de anio, ceros, NA, conflictos y febrero inalterado.\n")
