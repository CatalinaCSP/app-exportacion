# Validación realista y calibración de los rangos ------------------------------------
# La validación de entrenar_modelo() es optimista: predice 1 mes adelante conociendo el
# volumen real y el precio real del mes anterior. Aquí, en cambio, se simula el uso
# del dashboard: desde varios "orígenes" del pasado se entrena solo con los datos
# disponibles hasta ese mes y se pronostican los 12 meses siguientes igual que en la
# app (volumen supuesto, pronóstico recursivo). Se compara con lo que realmente pasó
# y con dos métodos simples calculados en el mismo origen.
#
# Con esos errores se calibran los rangos P10–P90: por especie-mercado (o especie, o
# global) se busca el factor que, aplicado a la distancia entre la mediana y P10/P90,
# deja el 80% de los precios reales dentro del rango.

# Atraso típico de Aduanas: con datos hasta el mes M, "hoy" es M + 2. Se usa para
# expresar los horizontes desde hoy ("mes actual", "próximo mes") en vez de desde el
# último dato publicado.
MESES_ATRASO_ADUANAS <- 2

PLAZOS <- c("Mes ya ocurrido, aún sin publicar", "Mes actual y siguiente", "2 a 4 meses adelante",
            "5 a 10 meses adelante")
plazo_desde_hoy <- function(h) {
  cut(h - MESES_ATRASO_ADUANAS, c(-Inf, -1, 1, 4, Inf), labels = PLAZOS)
}

# Modelo ajustado con todos los datos de `dk`, sin validación interna (más rápido)
entrenar_simple <- function(dk, vars = VARIABLES_BASE, num_trees = NUM_ARBOLES, frac = LIMPIEZA$frac_relevante) {
  v <- calcular_variables(dk, frac)
  niveles <- list(especie = sort(unique(dk$especie)), mercado = sort(unique(dk$mercado)))
  imputacion <- list(tc = stats::median(dk$tc, na.rm = TRUE))
  X <- preparar_matriz(v, niveles, imputacion)
  X <- X[!is.na(X$precio_ultimo), ]
  list(modelo = ajustar_ranger(X, vars, num_trees), variables = vars,
       niveles = niveles, imputacion = imputacion)
}

# Lo que se sabía del ajuste en el origen `o`: el valor final de ODEPA de los últimos
# AJUSTE$meses_provisorio meses aún no estaba (faltaban IVV). En esos meses el factor se
# reemplaza por el típico (mediana del mismo mes del año en el mercado o, si no hay, la
# nacional), calculado solo con factores ya definitivos en `o`. Sin esto, la validación
# usaría información que en ese momento no existía.
simular_ajuste_en <- function(dk, o, par = AJUSTE) {
  if (!"factor" %in% names(dk) || all(dk$ajuste == "Sin ajuste")) return(dk)
  conocido <- dk$ajuste == "ODEPA" & dk$mes <= o %m-% months(par$meses_provisorio)
  dk$factor_nacional[!conocido] <- NA_real_
  dk$factor[!conocido] <- NA_real_
  dk <- completar_factores_tipicos(dk, conocido, par)
  dk$fob_final <- dk$fob_declarado * dk$factor
  dk$fob_kg_final <- dk$fob_final / dk$kilos
  aj <- especie_entrena_ajustado(dk$especie)
  dk$fob <- ifelse(aj, dk$fob_final, dk$fob_declarado)
  dk$fob_kg <- dk$fob / dk$kilos
  dk
}

# La verdad contra la que se compara (y se calibra el rango) es el valor final
# (fob_kg_final), aunque el modelo de algunas especies aprenda del precio declarado.
# Las dos reglas simples usan también el valor final conocido en cada origen.
# Desde jul 2017 (unos 56 orígenes, ~9 min): con menos temporadas el rango quedaba
# calibrado por un solo episodio (la caída de la cereza en 2024–26).
validar_realista <- function(d, desde = as.Date("2017-07-01"), paso = 2, horizonte = 12, num_trees = NUM_ARBOLES) {
  if (!"fob_kg_final" %in% names(d)) d$fob_kg_final <- d$fob_kg
  origenes <- seq(desde, max(d$mes) %m-% months(1), by = paste(paso, "months"))
  res <- lapply(as.list(origenes), function(o) {
    dk <- simular_ajuste_en(d[d$mes <= o, ], o)
    f <- pronosticar_varios(entrenar_simple(dk, num_trees = num_trees), dk, horizonte = horizonte)
    if (is.null(f)) return(NULL)
    dk <- dk[order(dk$especie, dk$mercado, dk$mes), ]
    dk$rel <- as.logical(stats::ave(seq_len(nrow(dk)), dk$especie, dk$mercado,
                                    FUN = function(i) meses_relevantes(dk$mes[i], dk$kilos[i])))
    ult <- dk[dk$rel, ] |> dplyr::group_by(especie, mercado) |> dplyr::slice_max(mes, n = 1) |>
      dplyr::ungroup() |> dplyr::transmute(especie, mercado, ingenuo_ultimo = fob_kg_final)
    hace12 <- dk[dk$rel, ] |> dplyr::transmute(especie, mercado, mes = mes %m+% months(12), ingenuo_12 = fob_kg_final)
    message("  validación desde ", format(o, "%Y-%m"), ": ", nrow(f), " pronósticos")
    f |> dplyr::select(especie, mercado, mes, kilos_supuestos = kilos, p10, p50, p90) |>
      dplyr::inner_join(d |> dplyr::select(especie, mercado, mes, fob_kg = fob_kg_final, kilos),
                        by = c("especie", "mercado", "mes")) |>
      dplyr::left_join(ult, by = c("especie", "mercado")) |>
      dplyr::left_join(hace12, by = c("especie", "mercado", "mes")) |>
      dplyr::mutate(origen = o, h = meses_entre(o, mes))
  })
  dplyr::bind_rows(res)
}

# Calibración del rango, por lado. El rango del bosque suele ser asimétrico y, a veces,
# casi nulo hacia un lado; con un solo factor para ambos lados, ese lado angosto obligaba
# a un factor enorme que deformaba el rango completo (cereza a China: 0,00–7,52). Por eso:
#   - cada lado parte de un ancho mínimo de `piso` x mediana;
#   - el lado bajo se ensancha lo justo para que ~10% de los valores reales quede
#     debajo, y el alto para que ~10% quede encima (objetivo 80% en total).
# Nunca se angosta el rango (factores >= 1).
semiancho <- function(p10, p50, p90, piso = RANGO_PISO) {
  list(bajo = pmax(p50 - p10, piso * p50), alto = pmax(p90 - p50, piso * p50))
}

factores_rango <- function(bt, objetivo = 0.8, n_min = 40, piso = RANGO_PISO) {
  sa <- semiancho(bt$p10, bt$p50, bt$p90, piso)
  bt$r_bajo <- ifelse(bt$fob_kg < bt$p50, (bt$p50 - bt$fob_kg) / sa$bajo, 0)
  bt$r_alto <- ifelse(bt$fob_kg > bt$p50, (bt$fob_kg - bt$p50) / sa$alto, 0)
  q <- 1 - (1 - objetivo) / 2
  f <- function(r) max(1, unname(stats::quantile(r, q)))
  por <- function(g) bt |> dplyr::group_by(dplyr::across(dplyr::all_of(g))) |> dplyr::filter(dplyr::n() >= n_min) |>
    dplyr::summarise(s_bajo = f(r_bajo), s_alto = f(r_alto), .groups = "drop")
  list(objetivo = objetivo, piso = piso,
       global = c(s_bajo = f(bt$r_bajo), s_alto = f(bt$r_alto)),
       especie = por("especie"), combo = por(c("especie", "mercado")))
}

aplicar_factores <- function(pred, fa) {
  if (is.null(fa) || nrow(pred) == 0) return(pred)
  if (is.null(fa$piso)) fa$piso <- 0.05  # modelos guardados antes de RANGO_PISO
  lado <- function(col) {
    s <- fa$combo[[col]][match(paste(pred$especie, pred$mercado), paste(fa$combo$especie, fa$combo$mercado))]
    s_e <- fa$especie[[col]][match(pred$especie, fa$especie$especie)]
    ifelse(is.na(s), ifelse(is.na(s_e), fa$global[[col]], s_e), s)
  }
  sa <- semiancho(pred$p10, pred$p50, pred$p90, fa$piso)
  pred$p10 <- pmax(pred$p50 - lado("s_bajo") * sa$bajo, 0)
  pred$p90 <- pred$p50 + lado("s_alto") * sa$alto
  pred
}

# Historial de estimaciones (panel «Lo que estimamos vs lo que pasó» de Estimación) ------------
# La estimación del mes actual y siguiente de cada especie-mercado-mes en la validación realista,
# con el rango calibrado solo con los resultados de meses anteriores a su origen (lo que se sabía
# entonces). Orígenes con menos de `min_origenes` orígenes previos con resultados: fuera.
historial_estimaciones <- function(bt, min_origenes = 12) {
  cerca <- bt[plazo_desde_hoy(bt$h) == PLAZOS[2], ]
  out <- lapply(sort(unique(cerca$origen)), function(o) {
    conocido <- bt[bt$mes < o, ]
    if (length(unique(conocido$origen)) < min_origenes) return(NULL)
    aplicar_factores(cerca[cerca$origen == o, ], factores_rango(conocido))
  })
  h <- dplyr::bind_rows(out)
  if (nrow(h) == 0) return(NULL)
  h <- h[order(h$especie, h$mercado, h$mes, -as.numeric(h$origen)), ]
  h <- h[!duplicated(h[, c("especie", "mercado", "mes")]), ]  # una por mes: la más cercana
  h[, c("especie", "mercado", "mes", "origen", "p10", "p50", "p90", "fob_kg", "kilos")]
}

# Sesgo del valor central por especie, con el historial de estimaciones -------------------------
# mediana de (valor central / valor final - 1) y fracción bajo el valor final. lado: «bajo» o
# «sobre» si al menos `min_lado` de las estimaciones quedan de ese lado y la mediana se aleja
# `min_mediana` o más; NA si no hay sesgo claro. En dic-2026: uva, ciruela y kiwi, «bajo».
sesgo_especie <- function(historial, min_lado = 2 / 3, min_mediana = 0.05) {
  if (is.null(historial) || nrow(historial) == 0) return(NULL)
  s <- historial |> dplyr::group_by(especie) |>
    dplyr::summarise(n = dplyr::n(), mediana = stats::median(p50 / fob_kg - 1),
                     frac_bajo = mean(p50 < fob_kg), .groups = "drop")
  s$lado <- ifelse(s$frac_bajo >= min_lado & s$mediana <= -min_mediana, "bajo",
                   ifelse(1 - s$frac_bajo >= min_lado & s$mediana >= min_mediana, "sobre", NA_character_))
  as.data.frame(s)
}

# Resumen para mostrar en el dashboard
resumen_validacion <- function(bt) {
  pond <- function(e, w) sum(e * w) / sum(w) * 100
  c3 <- bt[!is.na(bt$ingenuo_12) & !is.na(bt$ingenuo_ultimo), ]
  c3$plazo <- plazo_desde_hoy(c3$h)
  c3$e_mod <- abs(c3$p50 - c3$fob_kg) / c3$fob_kg
  c3$e_12  <- abs(c3$ingenuo_12 - c3$fob_kg) / c3$fob_kg
  c3$e_ult <- abs(c3$ingenuo_ultimo - c3$fob_kg) / c3$fob_kg

  por_plazo <- c3 |> dplyr::group_by(plazo) |> dplyr::summarise(
    n = dplyr::n(), modelo = pond(e_mod, kilos), anio_anterior = pond(e_12, kilos),
    ultimo_precio = pond(e_ult, kilos), gana = mean(e_mod < e_12) * 100, .groups = "drop")

  # Cobertura del rango calibrado, fuera de muestra: factores con la primera mitad de
  # los orígenes, evaluados en la segunda
  ors <- sort(unique(bt$origen)); corte <- ors[floor(length(ors) / 2)]
  te <- aplicar_factores(bt[bt$origen > corte, ], factores_rango(bt[bt$origen <= corte, ]))
  cobertura <- mean(te$fob_kg >= te$p10 & te$fob_kg <= te$p90) * 100
  cobertura_sin <- mean(bt$fob_kg[bt$origen > corte] >= bt$p10[bt$origen > corte] &
                        bt$fob_kg[bt$origen > corte] <= bt$p90[bt$origen > corte]) * 100

  # Error típico por especie-mercado, en el mes actual y siguiente (lo más usado)
  cerca <- c3[c3$plazo == PLAZOS[2], ]
  por_combo <- cerca |> dplyr::group_by(especie, mercado) |>
    dplyr::summarise(n = dplyr::n(), error = pond(e_mod, kilos), error_anio_anterior = pond(e_12, kilos),
                     .groups = "drop")
  por_especie <- cerca |> dplyr::group_by(especie) |>
    dplyr::summarise(n = dplyr::n(), error = pond(e_mod, kilos), error_anio_anterior = pond(e_12, kilos),
                     .groups = "drop") |> dplyr::arrange(error)

  adelante <- c3[c3$h - MESES_ATRASO_ADUANAS >= 0, ]
  list(
    n = nrow(bt), n_origenes = length(ors), origenes = range(ors),
    por_plazo = por_plazo, por_combo = por_combo, por_especie = por_especie,
    error_adelante = pond(adelante$e_mod, adelante$kilos),
    error_adelante_anio_anterior = pond(adelante$e_12, adelante$kilos),
    cobertura_calibrada = cobertura, cobertura_sin_calibrar = cobertura_sin,
    cerca = cerca[, c("especie", "mercado", "mes", "fob_kg", "p50", "kilos")],
    historial = historial_estimaciones(bt),
    calculado = Sys.time()
  )
}

# Error típico de una especie-mercado en las pruebas (NA si no hay suficientes datos)
error_tipico <- function(validacion, especie_, mercado_, n_min = 8) {
  if (is.null(validacion)) return(NA_real_)
  pc <- validacion$por_combo
  i <- which(pc$especie == especie_ & pc$mercado == mercado_ & pc$n >= n_min)
  if (length(i)) pc$error[i] else NA_real_
}

# Huella de una validación: con qué dataset y qué código del modelo se calculó. Sirve para
# saber si un resultado guardado en experimentos/resultados/ sigue sirviendo de referencia.
ARCHIVOS_MODELO <- c("R/config.R", "R/dataset.R", "R/modelo.R", "R/validacion.R")
huella_validacion <- function() {
  md5 <- function(f) if (all(file.exists(f))) paste(unname(tools::md5sum(f)), collapse = "") else NA_character_
  # El código se compara sin los saltos de línea: git en Windows puede pasarlos de LF a CRLF
  # al hacer checkout, y eso no cambia el modelo
  md5_texto <- function(f) {
    if (!all(file.exists(f))) return(NA_character_)
    tmp <- tempfile(); on.exit(unlink(tmp))
    writeLines(unlist(lapply(f, readLines, encoding = "UTF-8", warn = FALSE)), tmp, useBytes = TRUE)
    unname(tools::md5sum(tmp))
  }
  list(dataset = md5(RUTAS$dataset), codigo = md5_texto(ARCHIVOS_MODELO), fecha = Sys.time())
}

# Guarda el resultado crudo de validar_realista() con su huella
guardar_validacion <- function(bt, nombre, carpeta = "experimentos/resultados") {
  dir.create(carpeta, showWarnings = FALSE, recursive = TRUE)
  attr(bt, "huella") <- huella_validacion()
  ruta <- file.path(carpeta, paste0("bt_", nombre, ".rds"))
  saveRDS(bt, ruta)
  invisible(ruta)
}
