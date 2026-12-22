# Variante probada y descartada (dic-2026): volumen importado por la UE desde los
# competidores (Eurostat, sin Chile) como variable del modelo.
#   comp_12:   log10(1 + toneladas de la especie en el mes m-12; si aún no se publicó, m-24)
#   comp_crec: toneladas de los 12 meses terminados en min(m-12, último mes conocido) /
#              los 12 meses anteriores (solo con COMP_VARIANTE = "B")
# En la validación, cada origen solo ve los datos de Eurostat publicados hasta esa fecha.
# Uso: Rscript experimentos/validar.R compA experimentos/variable_competencia_ue.R
# Resultado: error 14,66% (base) -> 14,69% (A) / 14,60% (B); Europa 13,76% -> 13,90% / 13,87%.
imp <- leer_importaciones_ue()
comp <- imp |> group_by(especie, mes) |> summarise(t = sum(toneladas[origen != "CL"]), .groups = "drop")
meses <- seq(as.Date("2013-01-01"), as.Date("2028-12-01"), by = "month")
comp <- tidyr::complete(comp, especie, mes = meses, fill = list(t = NA))
comp$t[comp$mes >= min(imp$mes) & comp$mes <= max(imp$mes) & is.na(comp$t)] <- 0
# Datos de Eurostat "conocidos" hasta HASTA (en la validación, el origen)
HASTA <- max(imp$mes)
# Búsqueda por índice: especie x mes en una matriz (se arma una vez)
esp_i <- sort(unique(comp$especie)); M <- matrix(NA_real_, length(esp_i), length(meses))
M[cbind(match(comp$especie, esp_i), match(comp$mes, meses))] <- comp$t
tval <- function(e, m) { x <- M[cbind(match(e, esp_i), match(m, meses))]; x[m > HASTA] <- NA; x }
vars_comp <- function(especie, mes) {
  m12 <- mes %m-% months(12); m24 <- mes %m-% months(24)
  v <- tval(especie, m12); v[is.na(v)] <- tval(especie, m24)[is.na(v)]  # si aún no se publica, el de hace 2 años
  suma <- function(e, fin) rowSums(matrix(sapply(0:11, function(k) tval(e, fin %m-% months(k))), nrow = length(e)))
  fin <- pmin(m12, HASTA)  # tendencia: 12 meses terminados en el último mes conocido (<= mes-12)
  crec <- suma(especie, fin) / suma(especie, fin %m-% months(12))
  data.frame(comp_12 = log10(1 + v), comp_crec = crec)
}
imputar <- function(x) { x[!is.finite(x)] <- NA; x[is.na(x)] <- stats::median(x, na.rm = TRUE); x }
cv_orig <- calcular_variables
calcular_variables <- function(d, frac = LIMPIEZA$frac_relevante) {
  v <- cv_orig(d, frac); vc <- vars_comp(v$especie, v$mes)
  v$comp_12 <- imputar(vc$comp_12); v$comp_crec <- imputar(vc$comp_crec); v
}
ae_orig <- armar_escenario
armar_escenario <- function(hist, especie_, mercado_, mes_obj, kilos, tc, frac = LIMPIEZA$frac_relevante) {
  e <- ae_orig(hist, especie_, mercado_, mes_obj, kilos, tc, frac); vc <- vars_comp(especie_, mes_obj)
  e$comp_12 <- ifelse(is.finite(vc$comp_12), vc$comp_12, 3); e$comp_crec <- ifelse(is.finite(vc$comp_crec), vc$comp_crec, 1); e
}
VARIABLES_BASE <- c(VARIABLES_BASE, if (Sys.getenv("COMP_VARIANTE", "A") == "A") "comp_12" else c("comp_12", "comp_crec"))
sa_orig <- simular_ajuste_en
simular_ajuste_en <- function(dk, o, ...) { HASTA <<- o; sa_orig(dk, o, ...) }
