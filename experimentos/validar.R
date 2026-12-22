# Corre la validación realista con el código actual (o con una variante) y guarda el
# resultado crudo para compararlo con comparar.R. Tarda unos 25–30 minutos.
#
#   Rscript experimentos/validar.R base                               # código actual
#   Rscript experimentos/validar.R <nombre> experimentos/<variante>.R  # variante
#
# Una variante es un script que, después de cargar R/, redefine funciones o
# VARIABLES_BASE (ver variable_competencia_ue.R). Salida: experimentos/resultados/bt_<nombre>.rds
args <- commandArgs(TRUE)
nombre <- args[1]; variante <- if (length(args) > 1) args[2] else NA
source("scripts/_cargar.R")
if (!is.na(variante)) source(variante, encoding = "UTF-8")
dir.create("experimentos/resultados", showWarnings = FALSE)
bt <- validar_realista(readRDS(RUTAS$dataset))
salida <- file.path("experimentos/resultados", paste0("bt_", nombre, ".rds"))
saveRDS(bt, salida)
cat("listo", nombre, nrow(bt), "pronósticos ->", salida, "\n")
