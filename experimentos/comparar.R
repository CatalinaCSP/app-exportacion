# Compara validaciones guardadas por validar.R (la primera es la referencia).
#   Rscript experimentos/comparar.R base compA compB
# Columnas: error (meses desde el siguiente al último dato, ponderado por kilos, contra el
# valor final), error de la regla «año anterior», error en Europa, cobertura del rango
# calibrado y error por especie. Todo en %.
source("scripts/_cargar.R")
pond <- function(e, w) sum(e * w) / sum(w) * 100
res <- list()
for (v in commandArgs(TRUE)) {
  bt <- readRDS(file.path("experimentos/resultados", paste0("bt_", v, ".rds")))
  r <- resumen_validacion(bt)
  ad <- bt[bt$h - MESES_ATRASO_ADUANAS >= 0 & !is.na(bt$ingenuo_12), ]
  pe <- ad |> group_by(especie) |> summarise(e = pond(abs(p50 - fob_kg) / fob_kg, kilos))
  eu <- ad[region_de(ad$mercado) == "Europa", ]
  res[[v]] <- c(error = r$error_adelante, anio_ant = r$error_adelante_anio_anterior,
                europa = pond(abs(eu$p50 - eu$fob_kg) / eu$fob_kg, eu$kilos),
                cobertura = r$cobertura_calibrada, setNames(pe$e, pe$especie))
}
print(round(do.call(rbind, res), 2))
