# Variante probada y descartada (dic-2026): variación interanual del último precio como variable del modelo.
#   var_ultimo = log(precio_ultimo / precio del mismo mes un año antes que ese último mes),
#                ambos de meses relevantes de la misma especie-mercado; 0 si no hay con qué
#                comparar. Dice si la temporada en curso viene sobre o bajo la anterior,
#                algo que precio_ultimo y precio_hace_12 por separado no muestran (el
#                segundo es del mes que se pronostica, no del último conocido).
# Solo usa meses anteriores al pronosticado, igual que precio_ultimo.
# Uso: Rscript experimentos/validar.R varA experimentos/variable_variacion_interanual.R
# Resultado: error 14,67% (base) -> 14,68%; cobertura 80,6% -> 80,7%; cereza 24,1% -> 24,0%,
# limón 11,9% -> 12,4%. Ruido: no se incorpora.

var_interanual <- function(p_ult, p_ref) {
  v <- log(p_ult / p_ref)
  v[!is.finite(v)] <- 0
  pmin(pmax(v, -1.5), 1.5)
}

cv_orig <- calcular_variables
calcular_variables <- function(d, frac = LIMPIEZA$frac_relevante) {
  v <- cv_orig(d, frac)
  ref <- v[v$relevante, c("especie", "mercado", "mes", "fob_kg")]
  ref$mes <- ref$mes %m+% months(12)          # precio que sirve de referencia a ese mes
  names(ref)[4] <- ".p_ref"
  v$.m_ult <- v$mes %m-% months(ifelse(is.na(v$meses_desde_ultimo), 0L, v$meses_desde_ultimo))
  v <- dplyr::left_join(v, ref, by = c("especie", "mercado", ".m_ult" = "mes"))
  v$var_ultimo <- var_interanual(v$precio_ultimo, v$.p_ref)
  v$var_ultimo[is.na(v$meses_desde_ultimo)] <- 0
  dplyr::select(v, -.m_ult, -.p_ref)
}

ae_orig <- armar_escenario
armar_escenario <- function(hist, especie_, mercado_, mes_obj, kilos, tc, frac = LIMPIEZA$frac_relevante) {
  e <- ae_orig(hist, especie_, mercado_, mes_obj, kilos, tc, frac)
  h <- hist[hist$especie == especie_ & hist$mercado == mercado_ & hist$mes < mes_obj, ]
  h <- h[order(h$mes), ]
  rel <- meses_relevantes(h$mes, h$kilos, frac)
  m_ult <- mes_obj %m-% months(e$meses_desde_ultimo)
  p_ref <- h$fob_kg[rel & h$mes == m_ult %m-% months(12)]
  e$var_ultimo <- var_interanual(e$precio_ultimo, if (length(p_ref)) p_ref[1] else NA_real_)
  e
}

VARIABLES_BASE <- c(VARIABLES_BASE, "var_ultimo")
