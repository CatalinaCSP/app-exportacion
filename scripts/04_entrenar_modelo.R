# Entrena el modelo de precio FOB, lo valida y lo guarda en models/modelo.rds.
# También precalcula los pronósticos de temporada de todas las especie-mercado
# (models/pronosticos.rds), que el dashboard solo lee.
#
# Dos validaciones:
#   - la interna de entrenar_modelo(): 1 mes adelante, con volumen real (optimista;
#     sirve para comparar variantes del modelo entre sí);
#   - la realista de R/validacion.R: simula el uso del dashboard desde varios orígenes
#     del pasado. Sus errores calibran los rangos P10–P90 y son las cifras que se
#     muestran en el dashboard. Tarda unos 10 minutos (orígenes desde julio de 2017).

source("scripts/_cargar.R")

d <- readRDS(RUTAS$dataset)
obj <- entrenar_modelo(d, meses_prueba = 12)

message("Validación realista (entrena desde varios orígenes del pasado)...")
bt <- validar_realista(d)
obj$calibracion <- factores_rango(bt)
obj$validacion  <- resumen_validacion(bt)
# Referencia para experimentos/comparar.R (no va a git): así queda al día en cada reentrenamiento
guardar_validacion(bt, "base")

saveRDS(obj, RUTAS$modelo, compress = "xz")  # xz: ~14 MB en vez de ~23 con gzip; carga en ~1 s
saveRDS(calcular_pronosticos(obj, d), RUTAS$pronosticos)

message("Modelo entrenado con ", obj$n_obs, " observaciones (",
        format(obj$rango_datos[1], "%Y-%m"), " a ", format(obj$rango_datos[2], "%Y-%m"), ")")
message("Variables: ", paste(obj$variables, collapse = ", "))
message("\nValidación interna, 1 mes adelante con volumen real (meses posteriores a ", format(obj$corte, "%Y-%m"), "):")
print(round(obj$metricas, 3))
v <- obj$validacion
message(sprintf("\nValidación realista: %d pronósticos desde %d orígenes", v$n, v$n_origenes))
print(v$por_plazo |> mutate(across(where(is.numeric), ~ round(.x, 1))))
message(sprintf("Cobertura del rango P10-P90 fuera de muestra: %.0f%% sin calibrar -> %.0f%% calibrado (objetivo 80%%)",
                v$cobertura_sin_calibrar, v$cobertura_calibrada))
message("\nImportancia de variables:")
print(round(obj$importancia, 4))
