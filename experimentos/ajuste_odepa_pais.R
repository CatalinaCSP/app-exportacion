# Variante INCORPORADA (dic-2026, modo C): valor final de ODEPA por especie-mercado-mes en vez del factor
# nacional del Banco Central. Hoy lo hace factores_odepa() en R/dataset.R. Se escribió para el
# código anterior (AJUSTE_BCCH, dataset con el factor del Banco Central): queda como registro y
# ya no corre tal cual.
#
# El Excel «Exportaciones» del Boletín de fruta de ODEPA trae desde 2015 el FOB por
# especie, país y mes. En los meses con más de ~6 meses ya incorpora los Informes de
# Variación de Valor: por temporada suma casi lo mismo que el Banco Central, pero viene
# por país y cubre también durazno, mandarina y limón.
#
# Cambia la verdad: en las tres corridas el error se mide contra
#   fob_kg_final = declarado x factor del mercado (ODEPA)
# Factor del mercado = (FOB ODEPA + K x factor nacional) / (FOB declarado + K), con K =
# US$ 1 millón: en mercados-mes chicos se acerca al factor nacional de ODEPA (que sigue
# las mismas reglas que el del Banco Central: mes, o temporada si el mes es chico). Los
# últimos AJUSTE_BCCH$meses_provisorio meses usan el factor típico (mediana del mismo
# mes del año, 3 años previos). Tope [0,5; 2].
#
# AJUSTE_ODEPA_MODO elige de qué precio aprende el modelo:
#   R  referencia: el modelo actual (factor nacional en Kiwi, Manzana, Pera y Palta;
#      declarado en el resto), medido contra la verdad nueva
#   A  factor del mercado en esas 4 especies
#   B  factor del mercado en todas las especies
#   C  como A, más Mandarina y Durazno y nectarín (las que mejoraron en B)
# En la validación, cada origen solo conoce los factores con más de meses_provisorio
# meses; los recientes se reemplazan por el típico conocido en ese momento.
#
#   AJUSTE_ODEPA_MODO=R Rscript experimentos/validar.R odeR experimentos/ajuste_odepa_pais.R
#   Rscript experimentos/comparar.R odeR odeA odeB

MODO <- Sys.getenv("AJUSTE_ODEPA_MODO", "A")
K_ODEPA <- 1e6
ARCHIVO_ODEPA_HIST <- "experimentos/resultados/odepa_hist.rds"

# FOB de ODEPA por especie-país-mes, todas las hojas del Excel (se baja una vez)
odepa_historico <- function() {
  if (file.exists(ARCHIVO_ODEPA_HIST)) return(readRDS(ARCHIVO_ODEPA_HIST))
  b <- buscar_boletin_odepa()
  xlsx <- tempfile(fileext = ".xlsx"); on.exit(unlink(xlsx))
  descargar_url(b$url, xlsx)
  o <- dplyr::bind_rows(lapply(readxl::excel_sheets(xlsx), function(h) {
    x <- janitor::clean_names(as.data.frame(readxl::read_excel(xlsx, sheet = h, col_types = "text")))
    x$mes <- lubridate::floor_date(as.Date(as.numeric(x$fecha), origin = "1899-12-30"), "month")
    x$especie <- asignar_especie(x$codigo_producto)
    x <- x[!is.na(x$especie) & !is.na(x$mes), ]
    data.frame(especie = x$especie, pais = normalizar_pais(x$pais), mes = x$mes,
               fob_o = as.numeric(x$valor_usd_fob))
  }))
  o <- o |> dplyr::group_by(especie, pais, mes) |> dplyr::summarise(fob_o = sum(fob_o), .groups = "drop")
  dir.create(dirname(ARCHIVO_ODEPA_HIST), showWarnings = FALSE, recursive = TRUE)
  saveRDS(o, ARCHIVO_ODEPA_HIST)
  o
}

# Mediana del mismo mes del año en los 3 años previos, entre los factores conocidos
tipico <- function(f, mes, conocido, mes_obj) {
  ok <- conocido & lubridate::month(mes) == lubridate::month(mes_obj) & mes < mes_obj &
    mes >= mes_obj %m-% months(12 * AJUSTE_BCCH$anios_tipico)
  if (any(ok)) stats::median(f[ok]) else NA_real_
}
acotar <- function(f) pmin(pmax(f, AJUSTE_BCCH$factor_min), AJUSTE_BCCH$factor_max)

agregar_factores_odepa <- function(d) {
  par <- AJUSTE_BCCH
  o <- odepa_historico()
  ultimo_o <- max(o$mes)
  # Nacional por especie-mes, con las reglas del Banco Central
  adu <- leer_cache_aduanas() |> dplyr::group_by(especie, mes) |> dplyr::summarise(fob_a = sum(fob), .groups = "drop")
  nac <- adu |>
    dplyr::left_join(o |> dplyr::group_by(especie, mes) |> dplyr::summarise(fob_o = sum(fob_o), .groups = "drop"),
                     by = c("especie", "mes")) |>
    dplyr::mutate(temporada = temporada_jul(mes)) |>
    dplyr::group_by(especie, temporada) |>
    dplyr::mutate(f_temp = sum(fob_o[!is.na(fob_o)]) / sum(fob_a[!is.na(fob_o)])) |>
    dplyr::ungroup() |>
    dplyr::mutate(f_nac = dplyr::case_when(is.na(fob_o) ~ NA_real_,
                                           fob_a >= par$fob_min_musd * 1e6 ~ fob_o / fob_a,
                                           TRUE ~ f_temp))
  # Por mercado
  om <- o |> dplyr::mutate(mercado = asignar_mercado(pais)) |>
    dplyr::group_by(especie, mercado, mes) |> dplyr::summarise(fob_o = sum(fob_o), .groups = "drop")
  d <- d |>
    dplyr::left_join(om, by = c("especie", "mercado", "mes")) |>
    dplyr::left_join(nac[, c("especie", "mes", "f_nac")], by = c("especie", "mes")) |>
    dplyr::mutate(f_nac = ifelse(mes <= ultimo_o, f_nac, NA_real_),
                  fob_o = ifelse(mes <= ultimo_o, dplyr::coalesce(fob_o, 0), NA_real_),
                  f_merc = (fob_o + K_ODEPA * f_nac) / (fob_declarado + K_ODEPA),
                  final_o = mes <= ultimo_o %m-% months(par$meses_provisorio))
  # Provisorios (o sin dato): factor típico; primero del mercado, si no, nacional
  d$f_nac[!d$final_o] <- NA_real_
  d$f_merc[!d$final_o] <- NA_real_
  d <- completar_tipicos(d, rep(TRUE, nrow(d)))
  d$f_nac <- acotar(d$f_nac); d$f_merc <- acotar(d$f_merc)
  d
}

# Rellena f_nac y f_merc donde son NA con el típico calculado solo con filas `conocido`
completar_tipicos <- function(d, conocido) {
  conocido <- conocido & !is.na(d$f_merc)
  for (g in split(seq_len(nrow(d)), d$especie)) {
    i_na <- g[is.na(d$f_nac[g])]
    if (length(i_na)) {
      un <- unique(d$mes[i_na])
      nac <- dplyr::distinct(d[g[conocido[g]], c("mes", "f_nac")])
      tn <- vapply(seq_along(un), function(k) tipico(nac$f_nac, nac$mes, rep(TRUE, nrow(nac)), un[k]), numeric(1))
      d$f_nac[i_na] <- dplyr::coalesce(tn[match(d$mes[i_na], un)], 1)
    }
  }
  for (g in split(seq_len(nrow(d)), paste(d$especie, d$mercado))) {
    i_na <- g[is.na(d$f_merc[g])]
    for (i in i_na) d$f_merc[i] <- tipico(d$f_merc[g], d$mes[g], conocido[g], d$mes[i])
    i_na <- i_na[is.na(d$f_merc[i_na])]
    d$f_merc[i_na] <- d$f_nac[i_na]
  }
  d
}

# Verdad y precio de entrenamiento según MODO
aplicar_modo <- function(d) {
  d$factor <- d$f_merc
  d$fob_final <- d$fob_declarado * d$f_merc
  d$fob_kg_final <- d$fob_final / d$kilos
  f_ent <- switch(MODO,
    R = ifelse(especie_entrena_ajustado(d$especie), d$f_nac, 1),
    A = ifelse(especie_entrena_ajustado(d$especie), d$f_merc, 1),
    B = d$f_merc,
    C = ifelse(especie_entrena_ajustado(d$especie) | d$especie %in% c("Mandarina", "Durazno y nectarín"),
               d$f_merc, 1))
  d$fob <- d$fob_declarado * f_ent
  d$fob_kg <- d$fob / d$kilos
  d
}

# En el origen o solo se conocen los factores de meses <= o - meses_provisorio
simular_ajuste_en <- function(dk, o, par = AJUSTE_BCCH) {
  conocido <- dk$final_o & dk$mes <= o %m-% months(par$meses_provisorio)
  dk$f_nac[!conocido] <- NA_real_
  dk$f_merc[!conocido] <- NA_real_
  dk <- completar_tipicos(dk, conocido)
  dk$f_nac <- acotar(dk$f_nac); dk$f_merc <- acotar(dk$f_merc)
  aplicar_modo(dk)
}

vr_orig <- validar_realista
validar_realista <- function(d, ...) {
  d <- aplicar_modo(agregar_factores_odepa(d))
  message("Ajuste ODEPA, modo ", MODO, ": factor del mercado mediana ", round(stats::median(d$f_merc), 3),
          ", P10-P90 ", paste(round(stats::quantile(d$f_merc, c(.1, .9)), 3), collapse = "-"))
  vr_orig(d, ...)
}
