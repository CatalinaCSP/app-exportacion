# Compara validaciones guardadas por validar.R (la primera es la referencia).
#   Rscript experimentos/comparar.R base compA compB
# Columnas: error (meses desde el siguiente al último dato, ponderado por kilos, contra el
# valor final), error de la regla «año anterior», error en Europa, cobertura del rango
# calibrado y error por especie. Todo en %.
#
# Se detiene si falta un resultado o si fue calculado con otro dataset u otro código del
# modelo que el actual (los resultados no van a git: en otro equipo o tras una
# actualización hay que volver a calcularlos).
source("scripts/_cargar.R")
nombres <- commandArgs(TRUE)
if (length(nombres) < 2) stop("Uso: Rscript experimentos/comparar.R base <variante> [...]")
actual <- huella_validacion()
rehacer <- function(v) if (v == "base") "Rscript experimentos/validar.R base (o reentrenar con actualizar_todo.R --forzar)" else
  paste0("Rscript experimentos/validar.R ", v, " experimentos/<variante>.R")
problemas <- character()
bts <- list()
for (v in nombres) {
  ruta <- file.path("experimentos/resultados", paste0("bt_", v, ".rds"))
  if (!file.exists(ruta)) { problemas <- c(problemas, sprintf("Falta %s. Calcularlo con: %s", ruta, rehacer(v))); next }
  bt <- readRDS(ruta); h <- attr(bt, "huella")
  if (is.null(h) || !identical(h$dataset, actual$dataset) || !identical(h$codigo, actual$codigo))
    problemas <- c(problemas, sprintf("%s está desactualizado (%s). Recalcular con: %s", v,
      if (is.null(h)) "no tiene huella: es anterior a este control" else
        paste("calculado el", format(h$fecha, "%Y-%m-%d"), "con otro dataset u otro código del modelo"), rehacer(v)))
  bts[[v]] <- bt
}
if (length(problemas)) stop("\n- ", paste(problemas, collapse = "\n- "), call. = FALSE)

pond <- function(e, w) sum(e * w) / sum(w) * 100
res <- lapply(bts, function(bt) {
  r <- resumen_validacion(bt)
  ad <- bt[bt$h - MESES_ATRASO_ADUANAS >= 0 & !is.na(bt$ingenuo_12), ]
  pe <- ad |> group_by(especie) |> summarise(e = pond(abs(p50 - fob_kg) / fob_kg, kilos))
  eu <- ad[region_de(ad$mercado) == "Europa", ]
  c(error = r$error_adelante, anio_ant = r$error_adelante_anio_anterior,
    europa = pond(abs(eu$p50 - eu$fob_kg) / eu$fob_kg, eu$kilos),
    cobertura = r$cobertura_calibrada, setNames(pe$e, pe$especie))
})
print(round(do.call(rbind, res), 2))
