# Portada: panorama de la temporada por fruta ---------------------------------------

# Logo de la marca: fruta naranja con hoja verde, sobre un círculo verde hoja
logo_marca <- function(tam = 30) {
  htmltools::HTML(sprintf(
    '<svg class="logo-marca" viewBox="0 0 32 32" width="%d" height="%d" aria-hidden="true">
       <circle cx="16" cy="16" r="16" fill="#1f5c32"/>
       <circle cx="15" cy="18.5" r="8" fill="#f28c28"/>
       <ellipse cx="12" cy="16.5" rx="2" ry="3" fill="#ffffff" opacity=".3"/>
       <path d="M15 10.8c0-2.4.7-4 2.2-5.2" stroke="#ffe2b8" stroke-width="1.6" fill="none" stroke-linecap="round"/>
       <path d="M17 8.4c2.6-3 6.6-2.8 8.2-1.3-2 2.9-5.4 3.6-8.2 1.3z" fill="#9bd16a"/>
     </svg>', tam, tam))
}

# Logo de Inference, quien hizo el dashboard (crédito en el pie): cuadrado con
# degradado azul-violeta y una línea de tendencia
logo_inference <- function(tam = 20) {
  htmltools::HTML(sprintf(
    '<svg class="logo-inference" viewBox="0 0 32 32" width="%d" height="%d" aria-hidden="true">
       <defs><linearGradient id="grad-inference" x1="0" y1="1" x2="1" y2="0">
         <stop offset="0" stop-color="#2563eb"/><stop offset="1" stop-color="#7c3aed"/></linearGradient></defs>
       <rect width="32" height="32" rx="8" fill="url(#grad-inference)"/>
       <path d="M8 21.5l5.2-5.6 3.6 3.4L24 11.5M19.4 11.5H24v4.6" fill="none" stroke="#fff"
             stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
     </svg>', tam, tam))
}

# Para cada especie, su mercado principal (el de más volumen en los últimos 36 meses sin
# contar los grupos «(otros)»,
# el mismo que la pestaña Estimación elige por defecto) y el mes de más volumen de la
# temporada en curso o la siguiente (mes_destacado()), comparado con el precio de ese
# mismo mes del año anterior. `incierto`: el rango se muestra como «muy incierto».
panorama_frutas <- function(hist, pronosticos) {
  ultimo <- max(hist$mes)
  recientes <- hist[hist$mes > ultimo %m-% months(36), ]
  vol <- stats::aggregate(kilos ~ especie + mercado, recientes, sum)
  vol <- vol[order(vol$especie, es_grupo(vol$mercado), -vol$kilos), ]  # grupos «(otros)» al final
  principal <- vol[!duplicated(vol$especie), c("especie", "mercado")]
  filas <- lapply(seq_len(nrow(principal)), function(i) {
    e <- principal$especie[i]; m <- principal$mercado[i]
    f <- pronosticos[pronosticos$especie == e & pronosticos$mercado == m, ]
    h <- hist[hist$especie == e & hist$mercado == m, ]
    vol_anual <- sum(h$kilos[h$mes > ultimo %m-% months(12)])
    mes <- if (nrow(f)) mes_destacado(f) else as.Date(NA)
    if (is.na(mes)) {
      return(data.frame(especie = e, mercado = m, mes = as.Date(NA), p10 = NA_real_, p50 = NA_real_,
                        p90 = NA_real_, incierto = FALSE, anterior = NA_real_, toneladas_12m = vol_anual / 1000))
    }
    r <- f[f$mes == mes, ]
    ant <- h$fob_kg[h$mes == mes %m-% months(12)]
    data.frame(especie = e, mercado = m, mes = mes, p10 = r$p10, p50 = r$p50, p90 = r$p90, incierto = r$incierto,
               anterior = if (length(ant)) ant else NA_real_, toneladas_12m = vol_anual / 1000)
  })
  out <- do.call(rbind, filas)
  out$variacion <- (out$p50 / out$anterior - 1) * 100
  # Orden: las especies de más volumen primero
  total <- tapply(recientes$kilos, recientes$especie, sum)
  out[order(-total[out$especie]), ]
}

# Mini-gráfico en SVG (sin JavaScript): precio observado de los últimos 36 meses
# (cortado en los meses sin envíos) y pronóstico punteado, con el mes destacado marcado.
sparkline_svg <- function(h, f, color, mes_destacado = NULL, ancho = 260, alto = 64) {
  ultimo <- max(h$mes)
  desde <- ultimo %m-% months(35)
  meses <- seq(desde, max(c(ultimo, f$mes)), by = "month")
  # Solo meses relevantes: los envíos marginales fuera de temporada tienen precios
  # atípicos que deforman la escala y entrecortan la línea
  h <- h[order(h$mes), ]
  h <- h[meses_relevantes(h$mes, h$kilos), ]
  obs <- h$fob_kg[match(meses, h$mes)]
  obs[meses > ultimo] <- NA
  pro <- f$p50[match(meses, f$mes)]
  todos <- c(obs, pro, f$p10[f$mes %in% meses], f$p90[f$mes %in% meses])
  rango <- range(todos, na.rm = TRUE)
  if (diff(rango) == 0) rango <- rango + c(-1, 1)
  pad <- 6
  x <- function(i) pad + (i - 1) / (length(meses) - 1) * (ancho - 2 * pad)
  y <- function(v) alto - pad - (v - rango[1]) / diff(rango) * (alto - 2 * pad)
  # Una polilínea por tramo consecutivo con datos
  tramos <- function(v) {
    ok <- !is.na(v)
    grupo <- cumsum(c(TRUE, diff(ok) != 0))
    lapply(split(which(ok), grupo[ok]), function(ix)
      paste(sprintf("%.1f,%.1f", x(ix), y(v[ix])), collapse = " "))
  }
  lineas_obs <- vapply(tramos(obs), function(p) sprintf(
    '<polyline points="%s" fill="none" stroke="%s" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" vector-effect="non-scaling-stroke"/>',
    p, color), character(1))
  # Banda P10–P90 del pronóstico (por tramos) y su mediana punteada
  banda <- character(0)
  if (nrow(f)) {
    i10 <- match(f$mes, meses)
    v10 <- rep(NA, length(meses)); v90 <- v10
    v10[i10] <- f$p10; v90[i10] <- f$p90
    ok <- !is.na(v10); grupo <- cumsum(c(TRUE, diff(ok) != 0))
    banda <- vapply(split(which(ok), grupo[ok]), function(ix) sprintf(
      '<polygon points="%s" fill="%s" fill-opacity="0.15" stroke="none"/>',
      paste(c(sprintf("%.1f,%.1f", x(ix), y(v90[ix])), sprintf("%.1f,%.1f", rev(x(ix)), rev(y(v10[ix])))),
            collapse = " "), color), character(1))
  }
  lineas_pro <- vapply(tramos(pro), function(p) sprintf(
    '<polyline points="%s" fill="none" stroke="%s" stroke-width="2" stroke-dasharray="2 3" stroke-linecap="round" vector-effect="non-scaling-stroke"/>',
    p, color), character(1))
  marca <- ""
  if (!is.null(mes_destacado) && !is.na(mes_destacado)) {
    i <- match(mes_destacado, meses)
    if (!is.na(i) && !is.na(pro[i])) marca <- sprintf(
      '<circle cx="%.1f" cy="%.1f" r="4" fill="#ffffff" stroke="%s" stroke-width="2"/>', x(i), y(pro[i]), color)
  }
  # Línea vertical tenue en el último dato: separa historia de pronóstico
  corte <- sprintf('<line x1="%.1f" x2="%.1f" y1="2" y2="%d" stroke="#ddd5c2" stroke-width="1" stroke-dasharray="2 2"/>',
                   x(match(ultimo, meses)), x(match(ultimo, meses)), alto - 2)
  htmltools::HTML(sprintf(
    '<svg class="sparkline" viewBox="0 0 %d %d" aria-hidden="true">%s%s%s%s%s</svg>',
    ancho, alto, corte, paste(banda, collapse = ""), paste(lineas_obs, collapse = ""),
    paste(lineas_pro, collapse = ""), marca))
}
