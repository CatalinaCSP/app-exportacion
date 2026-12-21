# Construcción del panel mensual especie x mercado -------------------------------
# Une las fuentes en una tabla con una fila por especie-mercado-mes:
#   fob_kg      precio FOB promedio (US$/kg) = FOB total / kilos netos
#   kilos, fob  volumen y valor exportados
#   pct_firme   % de kilos vendidos "a firme" (el resto, en consignación, declara
#               un FOB provisorio que luego puede ajustarse)
#   tc          dólar observado promedio del mes (CLP/US$)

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
    dplyr::mutate(fob_kg = fob / kilos) |>
    dplyr::filter(kilos >= LIMPIEZA$kilos_min_mes)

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
