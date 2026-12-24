# Construcción del panel mensual especie x mercado -------------------------------
# Une las fuentes en una tabla con una fila por especie-mercado-mes:
#   fob_kg_declarado, fob_declarado  precio FOB promedio (US$/kg) = FOB total / kilos
#               netos, tal como se declaró en los DUS
#   fob_kg_final, fob_final  lo mismo, ajustado con el valor final del Banco Central
#               (= declarado si la especie no tiene serie). Es la verdad contra la que
#               se valida el modelo y lo que muestra el Histórico como «ajustado».
#   fob_kg, fob el precio del que aprende el modelo: el final en
#               AJUSTE_BCCH$entrena_ajustado, el declarado en el resto
#   factor      fob_final / fob_declarado (1 si la especie no tiene serie)
#   ajuste      "Banco Central", "Banco Central (provisorio)", "Factor típico" o
#               "Sin ajuste" (ver factores_bcch())
#   kilos, fob  volumen y valor exportados
#   pct_firme   % de kilos vendidos "a firme" (el resto, en consignación, declara
#               un FOB provisorio que luego puede ajustarse)
#   tc          dólar observado promedio del mes (CLP/US$)

# Temporada julio–junio, p. ej. "2024-25" para nov 2024 o feb 2025
temporada_jul <- function(mes) {
  y <- lubridate::year(mes)
  y0 <- ifelse(lubridate::month(mes) >= 7, y, y - 1)
  sprintf("%d-%02d", y0, (y0 + 1) %% 100)
}

# Factor de ajuste por especie-mes: valor final del Banco Central / FOB declarado en
# los DUS (todos los países). Reglas (parámetros en AJUSTE_BCCH):
#   - meses con FOB declarado >= fob_min_musd: factor del mes;
#   - meses chicos (envíos marginales): factor de su temporada jul–jun;
#   - meses sin dato del Banco Central (o sin temporada con dato): "Factor típico",
#     la mediana del factor de ese mes del año en los anios_tipico años previos;
#   - los últimos meses_provisorio meses con dato: "Banco Central (provisorio)"; si
#     su factor cae fuera del tope, se usa el factor típico;
#   - especies sin serie: factor 1, "Sin ajuste".
# El factor se acota a [factor_min, factor_max].
factores_bcch <- function(adu, bcch, par = AJUSTE_BCCH) {
  dus <- adu |>
    dplyr::group_by(especie, mes) |>
    dplyr::summarise(fob_dus = sum(fob), .groups = "drop")
  con_serie <- ESPECIES$especie[!is.na(ESPECIES$serie_bcch)]
  if (is.null(bcch) || nrow(bcch) == 0) {
    return(dplyr::mutate(dus, factor = 1, ajuste = "Sin ajuste") |> dplyr::select(-fob_dus))
  }
  ultimo_bcch <- max(bcch$mes)
  f <- dus |>
    dplyr::left_join(dplyr::transmute(bcch, especie, mes, valor = valor_musd * 1e6), by = c("especie", "mes")) |>
    dplyr::mutate(temporada = temporada_jul(mes), con_serie = especie %in% con_serie) |>
    dplyr::group_by(especie, temporada) |>
    dplyr::mutate(f_temp = sum(valor[!is.na(valor)]) / sum(fob_dus[!is.na(valor)])) |>
    dplyr::ungroup() |>
    dplyr::mutate(
      f_temp = ifelse(is.finite(f_temp) & f_temp > 0, f_temp, NA_real_),
      factor = dplyr::case_when(
        !con_serie ~ 1,
        is.na(valor) ~ NA_real_,
        fob_dus >= par$fob_min_musd * 1e6 ~ valor / fob_dus,
        TRUE ~ f_temp),
      ajuste = dplyr::case_when(
        !con_serie ~ "Sin ajuste",
        is.na(factor) ~ "Factor típico",
        mes > ultimo_bcch %m-% months(par$meses_provisorio) ~ "Banco Central (provisorio)",
        TRUE ~ "Banco Central"))
  # Un mes provisorio con factor fuera del tope suele ser un dato preliminar incompleto
  # del Banco Central (p. ej. arándano oct 2026: 1,6 vs 4,6 US$ millones declarados):
  # se reemplaza por el factor típico en vez de recortarlo al tope
  raro <- f$ajuste == "Banco Central (provisorio)" & !is.na(f$factor) &
    (f$factor < par$factor_min | f$factor > par$factor_max)
  f$factor[raro] <- NA_real_
  f$ajuste[raro] <- "Factor típico"
  # Factor típico donde falta: mediana del mismo mes del año en los años previos
  falta <- which(is.na(f$factor))
  for (i in falta) {
    ref <- f$factor[f$especie == f$especie[i] & lubridate::month(f$mes) == lubridate::month(f$mes[i]) &
                      f$mes < f$mes[i] & f$mes >= f$mes[i] %m-% months(12 * par$anios_tipico) &
                      f$ajuste != "Factor típico"]
    f$factor[i] <- if (length(ref)) stats::median(ref) else 1
  }
  topado <- f$factor < par$factor_min | f$factor > par$factor_max
  if (any(topado)) {
    message("Ajuste Banco Central: ", sum(topado), " especie-mes con factor fuera de [",
            par$factor_min, ", ", par$factor_max, "], se usa el tope: ",
            paste(utils::head(paste0(f$especie[topado], " ", format(f$mes[topado], "%Y-%m"), " (",
                                     round(f$factor[topado], 2), ")"), 8), collapse = ", "))
  }
  f$factor <- pmin(pmax(f$factor, par$factor_min), par$factor_max)
  f[, c("especie", "mes", "factor", "ajuste")]
}

construir_dataset <- function(guardar = TRUE) {
  adu <- leer_cache_aduanas()
  if (is.null(adu) || nrow(adu) == 0) {
    stop("No hay datos de Aduanas. Ejecuta antes scripts/01_descargar_aduanas.R")
  }
  adu$fuente <- "Aduanas"

  ode <- leer_odepa()
  if (!is.null(ode) && nrow(ode) > 0) {
    ode <- dplyr::anti_join(ode, adu, by = c("especie", "pais", "mes"))
    ode$fuente <- "ODEPA"
    adu <- dplyr::bind_rows(adu, ode)
    message("ODEPA: ", nrow(ode), " filas agregadas para meses sin datos de Aduanas")
  }

  d <- adu |>
    dplyr::mutate(mercado = asignar_mercado(pais)) |>
    dplyr::group_by(especie, mercado, mes) |>
    dplyr::summarise(
      # pct_firme va antes que kilos: summarise calcula en orden y, después de
      # `kilos = sum(kilos)`, `kilos` sería el total y no los kilos de cada país.
      # Filas sin dato de modalidad (p. ej. ODEPA) no cuentan en el % a firme.
      pct_firme = sum(kilos_firme, na.rm = TRUE) / sum(kilos[!is.na(kilos_firme)]),
      fob       = sum(fob),
      kilos     = sum(kilos),
      fuente    = paste(sort(unique(fuente)), collapse = "+"),
      .groups = "drop"
    ) |>
    dplyr::relocate(pct_firme, .after = kilos) |>
    dplyr::filter(kilos >= LIMPIEZA$kilos_min_mes)

  # Ajuste con el valor final del Banco Central (mismo factor para todos los mercados
  # de una especie-mes: la serie del Banco Central es nacional)
  fac <- factores_bcch(adu, leer_exportaciones_bcch())
  d <- d |>
    dplyr::left_join(fac, by = c("especie", "mes")) |>
    dplyr::mutate(factor = dplyr::coalesce(factor, 1), ajuste = dplyr::coalesce(ajuste, "Sin ajuste"),
                  fob_declarado = fob, fob_kg_declarado = fob / kilos,
                  fob_final = fob * factor, fob_kg_final = fob_final / kilos,
                  fob = ifelse(especie_entrena_ajustado(especie), fob_final, fob_declarado),
                  fob_kg = fob / kilos)
  message("Ajuste Banco Central: ", paste(names(table(d$ajuste)), table(d$ajuste), sep = " ", collapse = " · "))

  tc <- leer_tipo_cambio()
  d <- if (!is.null(tc)) dplyr::left_join(d, tc[, c("mes", "tc")], by = "mes") else dplyr::mutate(d, tc = NA_real_)

  d <- dplyr::arrange(d, especie, mercado, mes)
  if (guardar) saveRDS(d, RUTAS$dataset)
  d
}

# % del volumen vendido a firme por especie en los últimos CONSIGNACION$meses (0 a 1),
# todos los mercados juntos. Solo cuenta filas con dato de modalidad (Aduanas).
pct_firme_reciente <- function(hist, meses = CONSIGNACION$meses) {
  h <- hist[hist$mes > max(hist$mes) %m-% months(meses) & !is.na(hist$pct_firme), ]
  sapply(split(h, h$especie), function(d) sum(d$pct_firme * d$kilos) / sum(d$kilos))
}

# ¿La especie se vende mayormente en consignación? (FOB declarado provisorio)
en_consignacion <- function(especie, firme, umbral = CONSIGNACION$umbral_firme) {
  f <- unname(firme[especie])
  !is.na(f) & f < umbral
}

# ¿La especie tiene serie del Banco Central (valor final)?
especie_ajustada <- function(especie) {
  especie %in% ESPECIES$especie[!is.na(ESPECIES$serie_bcch)]
}

# ¿El modelo aprende del precio ajustado (y no del declarado)?
especie_entrena_ajustado <- function(especie) {
  especie %in% intersect(AJUSTE_BCCH$entrena_ajustado, ESPECIES$especie[!is.na(ESPECIES$serie_bcch)])
}

# Cómo se obtiene la estimación de una especie, para avisos y tarjetas
texto_ajuste_estimacion <- function(especie) {
  if (especie_entrena_ajustado(especie)) {
    paste("precio ajustado con el valor final que registra el Banco Central (incluye los ajustes de valor",
          "posteriores al embarque). Los últimos meses son provisorios.")
  } else if (especie_ajustada(especie)) {
    paste("el valor central sigue el FOB declarado en Aduanas, y el rango está calibrado contra el valor final",
          "que registra el Banco Central. Por eso es ancho: la diferencia entre lo declarado y lo liquidado",
          "cambia mucho de un año a otro y nadie la anticipa bien.")
  } else NA_character_
}

# Aviso corto para tarjetas y la pestaña Estimación
texto_consignacion <- function(especie, firme) {
  paste0("Mayormente en consignación (", fmt_num(100 * firme[[especie]], 0), "% a firme): ",
         "el FOB declarado al embarque es provisorio y el valor final puede ser bastante distinto.")
}

# Países que cayeron en "Otros" (para ajustar MERCADOS en R/config.R)
paises_sin_mercado <- function(n = 20) {
  adu <- leer_cache_aduanas()
  adu |>
    dplyr::mutate(mercado = asignar_mercado(pais)) |>
    dplyr::filter(mercado == "Otros") |>
    dplyr::count(pais, wt = kilos / 1000, name = "toneladas", sort = TRUE) |>
    utils::head(n)
}

# «Datos de Aduanas hasta oct-2026», o «… y de ODEPA hasta nov-2026» si los últimos meses
# vienen solo de ODEPA (Aduanas aún no los publica)
texto_datos_hasta <- function(hist) {
  ultimo <- max(hist$mes)
  con_aduanas <- if ("fuente" %in% names(hist)) hist$mes[grepl("Aduanas", hist$fuente)] else hist$mes
  ult_aduanas <- if (length(con_aduanas)) max(con_aduanas) else ultimo
  if (ultimo > ult_aduanas) {
    paste0("Datos de Aduanas hasta ", fmt_mes(ult_aduanas), " y de ODEPA hasta ", fmt_mes(ultimo))
  } else paste0("Datos de Aduanas hasta ", fmt_mes(ultimo))
}
