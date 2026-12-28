# Retorno al productor (calculadora opcional de Estimación) ------------------------------------
# Del FOB al retorno con los números de la propia liquidación: no hay costos por defecto, porque
# cambian mucho entre exportadoras, packings, calibres y variedades y no hay datos públicos.
#   fob_kg       US$/kg
#   kg_caja      kilos netos por caja
#   comision     fracción del FOB (0,08 = 8%)
#   costos_caja  US$ por caja (vector; los NA no cuentan)
#   exportable   fracción de lo entregado que se exporta (NA: sin retorno por kilo entregado)
#   tc           pesos por dólar (NA: sin montos en pesos)
# Devuelve NULL si no hay comisión ni costos ingresados, o si faltan el FOB o los kilos por caja.
retorno_productor <- function(fob_kg, kg_caja, comision = NA, costos_caja = numeric(0),
                              exportable = NA, tc = NA) {
  num <- function(x) if (length(x) == 1 && is.numeric(x) && !is.na(x)) x else NA_real_
  fob_kg <- num(fob_kg); kg_caja <- num(kg_caja); comision <- num(comision)
  exportable <- num(exportable); tc <- num(tc)
  costos <- unlist(lapply(costos_caja, num))
  hay_costos <- !is.na(comision) || any(!is.na(costos))
  if (!hay_costos || is.na(fob_kg) || is.na(kg_caja) || kg_caja <= 0) return(NULL)
  caja <- fob_kg * kg_caja * (1 - ifelse(is.na(comision), 0, comision)) - sum(costos, na.rm = TRUE)
  kg_exp <- caja / kg_caja
  kg_ent <- if (!is.na(exportable)) kg_exp * exportable else NA_real_
  list(caja = caja, kg_exportado = kg_exp, kg_entregado = kg_ent,
       clp_kg_exportado = kg_exp * tc, clp_kg_entregado = kg_ent * tc, tc = tc)
}
