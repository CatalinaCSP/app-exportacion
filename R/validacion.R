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
entrenar_simple <- function(dk, vars = VARIABLES_BASE, num_trees = 300, frac = LIMPIEZA$frac_relevante) {
  v <- calcular_variables(dk, frac)
  niveles <- list(especie = sort(unique(dk$especie)), mercado = sort(unique(dk$mercado)))
  imputacion <- list(tc = stats::median(dk$tc, na.rm = TRUE))
  X <- preparar_matriz(v, niveles, imputacion)
  X <- X[!is.na(X$precio_ultimo), ]
  list(modelo = ajustar_ranger(X, vars, num_trees), variables = vars,
       niveles = niveles, imputacion = imputacion)
}

validar_realista <- function(d, desde = as.Date("2023-10-01"), paso = 2, horizonte = 12, num_trees = 300) {
  origenes <- seq(desde, max(d$mes) %m-% months(1), by = paste(paso, "months"))
  res <- lapply(as.list(origenes), function(o) {
    dk <- d[d$mes <= o, ]
    f <- pronosticar_varios(entrenar_simple(dk, num_trees = num_trees), dk, horizonte = horizonte)
    if (is.null(f)) return(NULL)
    dk <- dk[order(dk$especie, dk$mercado, dk$mes), ]
    dk$rel <- as.logical(stats::ave(seq_len(nrow(dk)), dk$especie, dk$mercado,
                                    FUN = function(i) meses_relevantes(dk$mes[i], dk$kilos[i])))
    ult <- dk[dk$rel, ] |> dplyr::group_by(especie, mercado) |> dplyr::slice_max(mes, n = 1) |>
      dplyr::ungroup() |> dplyr::transmute(especie, mercado, ingenuo_ultimo = fob_kg)
    hace12 <- dk[dk$rel, ] |> dplyr::transmute(especie, mercado, mes = mes %m+% months(12), ingenuo_12 = fob_kg)
    message("  validación desde ", format(o, "%Y-%m"), ": ", nrow(f), " pronósticos")
    f |> dplyr::select(especie, mercado, mes, kilos_supuestos = kilos, p10, p50, p90) |>
      dplyr::inner_join(d |> dplyr::select(especie, mercado, mes, fob_kg, kilos),
                        by = c("especie", "mercado", "mes")) |>
      dplyr::left_join(ult, by = c("especie", "mercado")) |>
      dplyr::left_join(hace12, by = c("especie", "mercado", "mes")) |>
      dplyr::mutate(origen = o, h = meses_entre(o, mes))
  })
  dplyr::bind_rows(res)
}

# Cuánto habría que ensanchar el rango para que el precio real quedara dentro
# (1 = justo en el borde del rango original)
ensanche_necesario <- function(real, p10, p50, p90) {
  ifelse(real >= p50, (real - p50) / pmax(p90 - p50, 1e-6 * p50),
                      (p50 - real) / pmax(p50 - p10, 1e-6 * p50))
}

# Factores de ensanche: por especie-mercado si hay al menos n_min pronósticos, si no
# por especie, si no global. Nunca se angosta el rango (factor >= 1).
factores_rango <- function(bt, objetivo = 0.8, n_min = 40) {
  bt$r <- ensanche_necesario(bt$fob_kg, bt$p10, bt$p50, bt$p90)
  f <- function(r) max(1, unname(stats::quantile(r, objetivo)))
  list(
    objetivo = objetivo,
    global  = f(bt$r),
    especie = bt |> dplyr::group_by(especie) |> dplyr::filter(dplyr::n() >= n_min) |>
      dplyr::summarise(s = f(r), .groups = "drop"),
    combo   = bt |> dplyr::group_by(especie, mercado) |> dplyr::filter(dplyr::n() >= n_min) |>
      dplyr::summarise(s = f(r), .groups = "drop")
  )
}

aplicar_factores <- function(pred, fa) {
  if (is.null(fa) || nrow(pred) == 0) return(pred)
  s <- fa$combo$s[match(paste(pred$especie, pred$mercado), paste(fa$combo$especie, fa$combo$mercado))]
  s_e <- fa$especie$s[match(pred$especie, fa$especie$especie)]
  s <- ifelse(is.na(s), ifelse(is.na(s_e), fa$global, s_e), s)
  pred$p10 <- pred$p50 - s * (pred$p50 - pred$p10)
  pred$p90 <- pred$p50 + s * (pred$p90 - pred$p50)
  pred$p10 <- pmax(pred$p10, 0)
  pred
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
