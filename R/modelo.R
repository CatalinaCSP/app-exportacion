# Modelo de precio FOB (US$/kg) ---------------------------------------------------
# Random forest de regresión por cuantiles (ranger, quantreg = TRUE). Entrega una
# estimación central (mediana suavizada, ver CUANTILES) y un rango P10-P90.
#
# Variables:
#   especie, mercado, mes_num     estacionalidad y diferencias estructurales
#   precio_ultimo                 último precio observado de esa especie-mercado
#   meses_desde_ultimo            cuánto tiempo pasó desde ese precio
#   precio_hace_12                precio del mismo mes el año anterior
#   kilos_log                     volumen del mes (más oferta -> menor precio)
#   tc                            dólar observado

VARIABLES_BASE <- c("especie", "mercado", "mes_num", "precio_ultimo", "meses_desde_ultimo",
                    "precio_hace_12", "kilos_log", "tc")
# Cuantiles que se piden al bosque. El valor central es el promedio de los cuantiles 40,
# 50 y 60, no la mediana sola: la mediana de un bosque de cuantiles siempre es un precio
# observado en el entrenamiento, y en ~5% de los pronósticos caía justo en el del mismo
# mes del año anterior (la portada mostraba «= igual que»). Suavizado: 0,3%, con el
# mismo error en la validación realista (dic-2026: 14,66% frente a 14,67%).
CUANTILES <- c(0.1, 0.4, 0.5, 0.6, 0.9)

# Árboles del bosque: los mismos en el modelo final y en la validación realista, así las
# cifras de error y cobertura que muestra el dashboard son las del modelo publicado.
# Con 500, models/modelo.rds pesaba 51 MB (23 mercados); con 300 y compresión xz, ~14 MB.
# El valor central cambió en promedio 0,4% al pasar de 500 a 300 (dic-2026).
NUM_ARBOLES <- 300

meses_entre <- function(a, b) {
  (lubridate::year(b) - lubridate::year(a)) * 12 + lubridate::month(b) - lubridate::month(a)
}

# Meses "relevantes" de una especie-mercado: los que tienen al menos `frac` del volumen
# del mayor mes de los últimos 12 (incluido el propio mes). Los envíos marginales fuera
# de temporada (p. ej. 94 t de cereza a China en abril, frente a 250.000 t en enero)
# no sirven como referencia de precio: no se usan como "último precio" ni como
# "precio de hace 12 meses". Solo mira hacia atrás, así que no usa información futura.
# `mes` y `kilos` deben venir de una sola especie-mercado, ordenados por mes.
meses_relevantes <- function(mes, kilos, frac = LIMPIEZA$frac_relevante) {
  if (frac <= 0) return(rep(TRUE, length(mes)))
  n <- meses_entre(min(mes), mes)
  ref <- vapply(seq_along(mes), function(i) max(kilos[n > n[i] - 12 & n <= n[i]]), numeric(1))
  kilos >= frac * ref
}

# Variables derivadas a partir del panel histórico
calcular_variables <- function(d, frac = LIMPIEZA$frac_relevante) {
  d <- d |>
    dplyr::arrange(especie, mercado, mes) |>
    dplyr::group_by(especie, mercado) |>
    dplyr::mutate(relevante = meses_relevantes(mes, kilos, frac),
                  # último mes relevante ANTERIOR a cada mes
                  .p_rel = dplyr::lag(ifelse(relevante, fob_kg, NA_real_)),
                  .m_rel = dplyr::lag(dplyr::if_else(relevante, mes, as.Date(NA)))) |>
    tidyr::fill(.p_rel, .m_rel, .direction = "down") |>
    dplyr::mutate(precio_ultimo      = .p_rel,
                  meses_desde_ultimo = meses_entre(.m_rel, mes)) |>
    dplyr::ungroup() |>
    dplyr::select(-.p_rel, -.m_rel)
  hace12 <- d |>
    dplyr::filter(relevante) |>
    dplyr::transmute(especie, mercado, mes = mes %m+% months(12), precio_hace_12 = fob_kg)
  d |>
    dplyr::left_join(hace12, by = c("especie", "mercado", "mes")) |>
    dplyr::mutate(precio_hace_12 = dplyr::coalesce(precio_hace_12, precio_ultimo),
                  mes_num   = lubridate::month(mes),
                  kilos_log = log10(kilos))
}

# Tipos y valores faltantes como los espera ranger
preparar_matriz <- function(d, niveles, imputacion) {
  d$especie <- factor(d$especie, levels = niveles$especie)
  d$mercado <- factor(d$mercado, levels = niveles$mercado)
  d$tc[is.na(d$tc)] <- imputacion$tc
  d
}

ajustar_ranger <- function(datos, vars, num_trees) {
  ranger::ranger(
    dependent.variable.name = "fob_kg",
    data = as.data.frame(datos[, c("fob_kg", vars)]),
    num.trees = num_trees,
    quantreg = TRUE,
    importance = "permutation",
    respect.unordered.factors = "order",
    min.node.size = 5,
    case.weights = sqrt(datos$kilos) / mean(sqrt(datos$kilos)), # meses con más volumen pesan más
    seed = 42
  )
}

predecir_cuantiles <- function(modelo, X, vars) {
  loadNamespace("ranger")  # registra predict.ranger aunque el modelo venga de readRDS()
  p <- predict(modelo, as.data.frame(X[, vars]), type = "quantiles", quantiles = CUANTILES)$predictions
  data.frame(p10 = p[, 1], p50 = rowMeans(p[, 2:4, drop = FALSE]), p90 = p[, 5])
}

entrenar_modelo <- function(d, meses_prueba = 12, num_trees = NUM_ARBOLES,
                            frac = LIMPIEZA$frac_relevante, ajustar_final = TRUE) {
  d <- calcular_variables(d, frac)
  vars <- VARIABLES_BASE
  if (all(is.na(d$tc)))          vars <- setdiff(vars, "tc")

  niveles    <- list(especie = sort(unique(d$especie)), mercado = sort(unique(d$mercado)))
  imputacion <- list(tc = stats::median(d$tc, na.rm = TRUE))
  X <- preparar_matriz(d, niveles, imputacion)
  X <- X[!is.na(X$precio_ultimo), ]

  # Validación temporal: entrenar hasta "corte" y evaluar los últimos meses
  corte <- max(X$mes) %m-% months(meses_prueba)
  tr <- X[X$mes <= corte, ]
  te <- X[X$mes > corte, ]
  m_val <- ajustar_ranger(tr, vars, num_trees)
  pred  <- cbind(te[, c("especie", "mercado", "mes", "kilos", "fob_kg", "precio_hace_12", "precio_ultimo")],
                 predecir_cuantiles(m_val, te, vars))
  pred$especie <- as.character(pred$especie)
  pred$mercado <- as.character(pred$mercado)

  err <- function(real, est, w) c(
    MAE  = mean(abs(real - est)),
    MAPE = mean(abs(real - est) / real) * 100,
    MAPE_pond = sum(abs(real - est) / real * w) / sum(w) * 100
  )
  metricas <- rbind(
    "Modelo (mediana)"                = err(pred$fob_kg, pred$p50, pred$kilos),
    "Ingenuo: mismo mes año anterior" = err(pred$fob_kg, pred$precio_hace_12, pred$kilos),
    "Ingenuo: último precio"          = err(pred$fob_kg, pred$precio_ultimo, pred$kilos)
  )
  cobertura <- mean(pred$fob_kg >= pred$p10 & pred$fob_kg <= pred$p90) * 100

  metricas_especie <- pred |>
    dplyr::group_by(especie) |>
    dplyr::summarise(n = dplyr::n(),
                     MAPE_modelo  = mean(abs(fob_kg - p50) / fob_kg) * 100,
                     MAPE_ingenuo = mean(abs(fob_kg - precio_hace_12) / fob_kg) * 100,
                     .groups = "drop")

  # Modelo final con todos los datos (ajustar_final = FALSE solo para comparar variantes)
  m <- if (ajustar_final) ajustar_ranger(X, vars, num_trees) else m_val

  list(
    modelo           = m,
    variables        = vars,
    frac_relevante   = frac,
    niveles          = niveles,
    imputacion       = imputacion,
    metricas         = metricas,
    cobertura_p10_p90 = cobertura,
    metricas_especie = metricas_especie,
    pred_prueba      = pred,
    corte            = corte,
    importancia      = sort(m$variable.importance, decreasing = TRUE),
    n_obs            = nrow(X),
    rango_datos      = range(X$mes),
    entrenado        = Sys.time()
  )
}

# Escenarios y pronóstico ----------------------------------------------------------

valores_defecto <- function(hist, especie_, mercado_, mes_obj, frac = LIMPIEZA$frac_relevante) {
  h  <- hist[hist$especie == especie_ & hist$mercado == mercado_, ]
  h  <- h[order(h$mes), ]
  hm <- h[lubridate::month(h$mes) == lubridate::month(mes_obj) & h$mes < mes_obj, ]
  hm <- utils::tail(hm[order(hm$mes), ], 3)
  kilos <- if (nrow(hm)) stats::median(hm$kilos) else if (nrow(h)) stats::median(h$kilos) else NA_real_

  tc <- hist$tc[!is.na(hist$tc)]
  tc <- if (length(tc)) hist$tc[!is.na(hist$tc)][which.max(hist$mes[!is.na(hist$tc)])] else NA_real_

  # En temporada: ese mes del año fue relevante (no un envío marginal) en al menos
  # dos años distintos. Mismo umbral que el precio de referencia.
  rel <- if (nrow(h)) meses_relevantes(h$mes, h$kilos, frac) else logical(0)
  temporadas <- unique(lubridate::year(h$mes[rel & lubridate::month(h$mes) == lubridate::month(mes_obj)]))
  list(kilos = kilos, tc = tc, en_temporada = length(temporadas) >= 2)
}

armar_escenario <- function(hist, especie_, mercado_, mes_obj, kilos, tc,
                            frac = LIMPIEZA$frac_relevante) {
  h <- hist[hist$especie == especie_ & hist$mercado == mercado_ & hist$mes < mes_obj, ]
  if (nrow(h) == 0) stop("No hay historia para ", especie_, " en ", mercado_)
  h <- h[order(h$mes), ]
  # Igual que al entrenar: último precio y precio de hace 12 meses solo de meses
  # relevantes (si no hay ninguno, el último mes con envíos)
  rel <- meses_relevantes(h$mes, h$kilos, frac)
  ult <- if (any(rel)) h[max(which(rel)), ] else h[nrow(h), ]
  p12 <- h$fob_kg[rel & h$mes == mes_obj %m-% months(12)]
  data.frame(
    especie = especie_, mercado = mercado_, mes = mes_obj,
    mes_num = lubridate::month(mes_obj),
    precio_ultimo = ult$fob_kg,
    meses_desde_ultimo = meses_entre(ult$mes, mes_obj),
    precio_hace_12 = if (length(p12)) p12[1] else ult$fob_kg,
    kilos = kilos, kilos_log = log10(kilos),
    tc = tc,
    stringsAsFactors = FALSE
  )
}

# Precio observado del mismo mes del año anterior (solo meses relevantes), indexado
# por el mes al que sirve de referencia
precios_anio_anterior <- function(hist, frac = LIMPIEZA$frac_relevante) {
  hist <- hist[order(hist$especie, hist$mercado, hist$mes), ]
  rel <- as.logical(stats::ave(seq_len(nrow(hist)), hist$especie, hist$mercado,
                               FUN = function(i) meses_relevantes(hist$mes[i], hist$kilos[i], frac)))
  data.frame(especie = hist$especie[rel], mercado = hist$mercado[rel],
             mes = hist$mes[rel] %m+% months(12), p12 = hist$fob_kg[rel])
}

# Mezcla con el precio del año anterior (ver MEZCLA en R/config.R): desde
# MEZCLA$desde_meses después del último dato, desplaza P10, P50 y P90 hacia el
# precio del año anterior. Guarda la mediana del modelo solo en p50_modelo.
mezclar_anio_anterior <- function(pred, p12, ultimo_mes) {
  pred$p50_modelo <- pred$p50
  i <- match(paste(pred$especie, pred$mercado, pred$mes), paste(p12$especie, p12$mercado, p12$mes))
  usar <- !is.na(i) & meses_entre(ultimo_mes, pred$mes) >= MEZCLA$desde_meses
  delta <- ifelse(usar, MEZCLA$peso_anio_anterior * (p12$p12[i] - pred$p50), 0)
  pred$p10 <- pmax(pred$p10 + delta, 0)
  pred$p50 <- pred$p50 + delta
  pred$p90 <- pred$p90 + delta
  pred$mezcla <- usar
  pred
}

predecir_escenario <- function(obj, escenario) {
  X <- preparar_matriz(escenario, obj$niveles, obj$imputacion)
  # Rangos calibrados con la validación realista (R/validacion.R), si el modelo la tiene
  aplicar_factores(cbind(escenario, predecir_cuantiles(obj$modelo, X, obj$variables)), obj$calibracion)
}

# Pronóstico recursivo de los próximos meses de temporada: cada mediana estimada
# pasa a ser el "último precio" del mes siguiente.
#
# Calcula varias especie-mercado a la vez (por defecto, todas las de `hist`): en
# cada mes del horizonte arma los escenarios de todas las combinaciones en temporada
# y los predice en un solo llamado al modelo. Cada llamado cuesta casi lo mismo con
# 1 o con 100 filas, así que esto es mucho más rápido que ir combinación por combinación.
pronosticar_varios <- function(obj, hist, combos = NULL, horizonte = 15,
                               tc = NULL, ajuste_kilos = 1) {
  if (is.null(combos)) combos <- dplyr::distinct(hist, especie, mercado)
  if (is.null(tc)) {
    con_tc <- !is.na(hist$tc)
    tc <- if (any(con_tc)) hist$tc[con_tc][which.max(hist$mes[con_tc])] else NA_real_
  }
  hs <- lapply(seq_len(nrow(combos)), function(i)
    hist[hist$especie == combos$especie[i] & hist$mercado == combos$mercado[i], ])
  hs <- hs[vapply(hs, nrow, integer(1)) > 0]
  if (length(hs) == 0) return(NULL)

  p12 <- precios_anio_anterior(hist)
  inicio <- max(hist$mes) %m+% months(1)
  meses  <- seq(inicio, by = "month", length.out = horizonte)
  out <- list()
  for (i in seq_along(meses)) {
    mo <- meses[i]
    idx <- integer(0)
    esc <- list()
    for (k in seq_along(hs)) {
      h  <- hs[[k]]
      dv <- valores_defecto(h, h$especie[1], h$mercado[1], mo)
      if (!dv$en_temporada || is.na(dv$kilos)) next
      idx <- c(idx, k)
      esc[[length(esc) + 1]] <- armar_escenario(h, h$especie[1], h$mercado[1], mo,
                                                kilos = dv$kilos * ajuste_kilos, tc = tc)
    }
    if (length(esc) == 0) next
    p <- predecir_escenario(obj, dplyr::bind_rows(esc))
    # El encadenamiento usa la mediana del modelo; lo que se entrega va mezclado
    out[[length(out) + 1]] <- mezclar_anio_anterior(p, p12, max(hist$mes))
    for (j in seq_along(idx)) {
      k <- idx[j]
      hs[[k]] <- dplyr::bind_rows(hs[[k]], data.frame(
        especie = p$especie[j], mercado = p$mercado[j], mes = mo, fob_kg = p$p50[j],
        kilos = p$kilos[j], tc = p$tc[j], pronostico = TRUE))
    }
  }
  if (length(out) == 0) return(NULL)
  res <- dplyr::arrange(dplyr::bind_rows(out), especie, mercado, mes)
  rownames(res) <- NULL
  res
}

pronosticar_temporada <- function(obj, hist, especie_, mercado_, horizonte = 12,
                                  tc = NULL, ajuste_kilos = 1) {
  pronosticar_varios(obj, hist, data.frame(especie = especie_, mercado = mercado_),
                     horizonte = horizonte, tc = tc, ajuste_kilos = ajuste_kilos)
}

# Qué se muestra de cada pronóstico (ver VISIBLE en R/config.R):
#   pct_peak  volumen supuesto / el del mes de más volumen de esa especie-mercado
#   marginal  envíos marginales: no se muestra estimación
#   incierto  rango demasiado ancho: se muestra «rango muy incierto» en vez de los números
# El pronóstico guardado cubre 15 meses, así que el mes peak siempre está entre ellos.
marcar_visibles <- function(pron) {
  if (is.null(pron) || nrow(pron) == 0) return(pron)
  peak <- stats::ave(pron$kilos, pron$especie, pron$mercado, FUN = function(k) max(k, na.rm = TRUE))
  pron$pct_peak <- pron$kilos / peak
  pron$marginal <- pron$pct_peak < VISIBLE$frac_peak
  pron$incierto <- rango_incierto(pron$p10, pron$p50, pron$p90)
  pron
}

rango_incierto <- function(p10, p50, p90) {
  p10 < VISIBLE$p10_min * p50 | p90 > VISIBLE$ratio_max * p10
}

# Mes que destaca la portada para una especie-mercado: el de más volumen de la
# temporada en curso o la siguiente. Una temporada es un tramo de meses seguidos que no
# son marginales; se toma el primero que llega a VISIBLE$frac_destacado del mes peak
# (así, si de la temporada en curso solo queda la cola, se pasa a la siguiente).
# Nunca un mes que ya pasó (aunque Aduanas aún no lo publique): se parte en `desde`.
# La cereza muestra enero y no noviembre. NA si no hay meses que no sean marginales.
mes_destacado <- function(f, desde = lubridate::floor_date(Sys.Date(), "month")) {
  f <- f[order(f$mes), ]
  f <- f[!f$marginal & f$mes >= desde, ]
  if (nrow(f) == 0) return(as.Date(NA))
  tramo <- cumsum(c(TRUE, meses_entre(utils::head(f$mes, -1), f$mes[-1]) != 1))
  maximo <- tapply(f$pct_peak, tramo, max)
  elegido <- as.integer(names(maximo))[match(TRUE, maximo >= VISIBLE$frac_destacado)]
  if (is.na(elegido)) elegido <- as.integer(names(which.max(maximo)))
  f <- f[tramo == elegido, ]
  f$mes[which.max(f$kilos)]
}

# Pronósticos de todas las combinaciones, guardados junto al modelo. Se recalculan
# (y se vuelven a guardar) si faltan o son más antiguos que el dataset o el modelo.
calcular_pronosticos <- function(obj, hist, horizonte = 15) {
  list(pronosticos = pronosticar_varios(obj, hist, horizonte = horizonte),
       horizonte = horizonte, ultimo_mes = max(hist$mes), calculado = Sys.time())
}

cargar_pronosticos <- function(obj, hist, horizonte = 15) {
  ruta <- RUTAS$pronosticos
  vigente <- file.exists(ruta) &&
    file.mtime(ruta) >= max(file.mtime(c(RUTAS$dataset, RUTAS$modelo)), na.rm = TRUE)
  if (vigente) {
    pr <- readRDS(ruta)
    if (identical(pr$horizonte, horizonte) && identical(pr$ultimo_mes, max(hist$mes))) {
      return(marcar_visibles(pr$pronosticos))
    }
  }
  message("Calculando los pronósticos de temporada (se hace una vez)...")
  pr <- calcular_pronosticos(obj, hist, horizonte)
  tryCatch(saveRDS(pr, ruta), error = function(e)
    message("No se pudieron guardar los pronósticos en ", ruta, ": ", conditionMessage(e)))
  marcar_visibles(pr$pronosticos)
}
