# Construcción del panel mensual especie x mercado -------------------------------
# Une las fuentes en una tabla con una fila por especie-mercado-mes:
#   fob_kg_declarado, fob_declarado  precio FOB promedio (US$/kg) = FOB total / kilos
#               netos, tal como se declaró en los DUS
#   fob_kg_final, fob_final  lo mismo, ajustado con el valor final de ODEPA del mercado
#               (incluye los Informes de Variación de Valor). Es la verdad contra la que
#               se valida el modelo y lo que muestra el Histórico como «ajustado».
#   fob_kg, fob el precio del que aprende el modelo: el final en
#               AJUSTE$entrena_ajustado, el declarado en el resto
#   factor      fob_final / fob_declarado (factor del mercado)
#   factor_nacional  el de la especie-mes, todos los países (respaldo del típico)
#   ajuste      "ODEPA" (valor final), "Factor típico" (últimos meses, aún sin valor
#               final) o "Sin ajuste" (no hay serie de ODEPA guardada); ver factores_odepa()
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

acotar_factor <- function(f, par = AJUSTE) pmin(pmax(f, par$factor_min), par$factor_max)

# Mediana de f en el mismo mes del año que mes_obj, en los anios_tipico años previos,
# entre las filas `conocido`
factor_tipico <- function(f, mes, conocido, mes_obj, par = AJUSTE) {
  ok <- conocido & lubridate::month(mes) == lubridate::month(mes_obj) & mes < mes_obj &
    mes >= mes_obj %m-% months(12 * par$anios_tipico)
  if (any(ok)) stats::median(f[ok]) else NA_real_
}

# Rellena factor_nacional y factor donde son NA con el típico, calculado solo con las
# filas `conocido`: el nacional con la especie; el del mercado con el mismo
# especie-mercado y, si no hay, el nacional. Sin referencia, el nacional es 1.
completar_factores_tipicos <- function(d, conocido, par = AJUSTE) {
  conocido <- conocido & !is.na(d$factor)
  for (g in split(seq_len(nrow(d)), d$especie)) {
    i_na <- g[is.na(d$factor_nacional[g])]
    if (length(i_na)) {
      un <- unique(d$mes[i_na])
      nac <- dplyr::distinct(d[g[conocido[g]], c("mes", "factor_nacional")])
      tn <- vapply(seq_along(un), function(k)
        factor_tipico(nac$factor_nacional, nac$mes, rep(TRUE, nrow(nac)), un[k], par), numeric(1))
      d$factor_nacional[i_na] <- dplyr::coalesce(tn[match(d$mes[i_na], un)], 1)
    }
  }
  for (g in split(seq_len(nrow(d)), paste(d$especie, d$mercado))) {
    i_na <- g[is.na(d$factor[g])]
    for (i in i_na) d$factor[i] <- factor_tipico(d$factor[g], d$mes[g], conocido[g], d$mes[i], par)
    i_na <- i_na[is.na(d$factor[i_na])]
    d$factor[i_na] <- d$factor_nacional[i_na]
  }
  d$factor_nacional <- acotar_factor(d$factor_nacional, par)
  d$factor <- acotar_factor(d$factor, par)
  d
}

# Factor de ajuste por especie-mercado-mes con el valor final de ODEPA (`ode`, por
# especie-país-mes) sobre `d` (panel con fob = FOB declarado del mercado). `adu`: los DUS
# por país, para el factor nacional. Reglas y parámetros en AJUSTE (R/config.R). Agrega
# factor, factor_nacional y ajuste.
factores_odepa <- function(d, adu, ode, par = AJUSTE) {
  if (is.null(ode) || nrow(ode) == 0) {
    message("Ajuste ODEPA: no hay serie guardada (", ruta_odepa_historico(), "); el precio queda como se declaró")
    return(dplyr::mutate(d, factor = 1, factor_nacional = 1, ajuste = "Sin ajuste"))
  }
  ultimo <- max(ode$mes)
  nac <- adu |>
    dplyr::group_by(especie, mes) |>
    dplyr::summarise(fob_a = sum(fob), .groups = "drop") |>
    dplyr::left_join(ode |> dplyr::group_by(especie, mes) |> dplyr::summarise(fob_o = sum(fob_usd), .groups = "drop"),
                     by = c("especie", "mes")) |>
    dplyr::mutate(temporada = temporada_jul(mes)) |>
    dplyr::group_by(especie, temporada) |>
    dplyr::mutate(f_temp = sum(fob_o[!is.na(fob_o)]) / sum(fob_a[!is.na(fob_o)])) |>
    dplyr::ungroup() |>
    dplyr::mutate(factor_nacional = dplyr::case_when(
      is.na(fob_o) ~ NA_real_,
      fob_a >= par$fob_min_musd * 1e6 ~ fob_o / fob_a,
      TRUE ~ f_temp))
  om <- ode |>
    dplyr::mutate(mercado = asignar_mercado(pais)) |>
    dplyr::group_by(especie, mercado, mes) |>
    dplyr::summarise(fob_o = sum(fob_usd), .groups = "drop")
  k <- par$k_mercado_musd * 1e6
  d <- d |>
    dplyr::left_join(om, by = c("especie", "mercado", "mes")) |>
    dplyr::left_join(nac[, c("especie", "mes", "factor_nacional")], by = c("especie", "mes")) |>
    dplyr::mutate(
      final = mes <= ultimo %m-% months(par$meses_provisorio),
      factor_nacional = ifelse(final, factor_nacional, NA_real_),
      factor = ifelse(final, (dplyr::coalesce(fob_o, 0) + k * factor_nacional) / (fob + k), NA_real_),
      ajuste = ifelse(final & !is.na(factor), "ODEPA", "Factor típico")) |>
    dplyr::select(-fob_o, -final)
  completar_factores_tipicos(d, rep(TRUE, nrow(d)), par)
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

  # Ajuste con el valor final de ODEPA, por especie-mercado-mes. El factor nacional se
  # calcula con los DUS de Aduanas (no con el complemento de ODEPA, que aún no tiene
  # valor final)
  d <- factores_odepa(d, adu[adu$fuente == "Aduanas", ], leer_odepa_historico())
  d <- d |>
    dplyr::mutate(fob_declarado = fob, fob_kg_declarado = fob / kilos,
                  fob_final = fob * factor, fob_kg_final = fob_final / kilos,
                  fob = ifelse(especie_entrena_ajustado(especie), fob_final, fob_declarado),
                  fob_kg = fob / kilos)
  message("Ajuste ODEPA: ", paste(names(table(d$ajuste)), table(d$ajuste), sep = " ", collapse = " · "))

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

# ¿La especie tiene precio ajustado con el valor final? Con la serie de ODEPA, todas
especie_ajustada <- function(especie) {
  especie %in% ESPECIES$especie
}

# ¿El modelo aprende del precio ajustado (y no del declarado)?
especie_entrena_ajustado <- function(especie) {
  especie %in% AJUSTE$entrena_ajustado
}

# Cómo se obtiene la estimación de una especie, para avisos y tarjetas
texto_ajuste_estimacion <- function(especie) {
  if (especie_entrena_ajustado(especie)) {
    paste("precio ajustado con el valor final que registra ODEPA en cada mercado (incluye los ajustes de valor",
          "posteriores al embarque). Los últimos meses usan un ajuste típico.")
  } else if (especie_ajustada(especie)) {
    paste("el valor central sigue el FOB declarado en Aduanas, y el rango está calibrado contra el valor final",
          "que registra ODEPA. Por eso es ancho: la diferencia entre lo declarado y lo liquidado",
          "cambia mucho de un año a otro y nadie la anticipa bien.")
  } else NA_character_
}

# Versión corta, para el aviso de Estimación (el texto completo va en la ayuda de Inicio)
texto_ajuste_corto <- function(especie) {
  if (especie_entrena_ajustado(especie)) {
    "precio ajustado con el valor final de ODEPA en cada mercado; los últimos meses, con un ajuste típico."
  } else if (especie_ajustada(especie)) {
    "el valor central sigue el FOB declarado en Aduanas y el rango se calibró con el valor final de ODEPA, que varía mucho: por eso es ancho."
  } else NA_character_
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
