# Avance de la temporada -----------------------------------------------------------------
# Cuánto se lleva exportado de una especie en la temporada en curso (la que contiene el
# último mes con datos), por mercado, frente a los mismos meses de la temporada anterior.
# Es contexto, no una señal de precio: en estos datos el volumen casi no anticipó el precio
# (correlación −0,07 entre los cambios de volumen y de precio de temporadas completas por
# especie-mercado; +0,12 entre el volumen de los tres primeros meses y el precio del resto).

# Primer mes de la temporada que contiene `mes`
inicio_temporada <- function(especie, mes) {
  m0 <- INICIO_TEMPORADA[[especie]]
  a <- lubridate::year(mes) - (lubridate::month(mes) < m0)
  as.Date(sprintf("%d-%02d-01", a, m0))
}

# Nombre de la temporada que empieza en `desde`: «2026-27» si cruza el año, si no «2026»
nombre_temporada <- function(desde) {
  a <- lubridate::year(desde)
  if (lubridate::month(desde) == 1) as.character(a) else sprintf("%d-%02d", a, (a + 1) %% 100)
}

# Devuelve NULL si la especie no tiene envíos en ninguna de las dos temporadas a la fecha.
# Si no, una lista con:
#   temporada, desde, hasta       nombre y meses de la temporada en curso con datos
#   odepa                         meses de ese tramo que vienen de ODEPA (aún sin Aduanas)
#   tabla                         mercado, actual, anterior (kg), variacion (NA bajo
#                                 AVANCE_MIN_T t a la fecha anterior); los `top` mercados
#                                 de mayor volumen, más el `mercado` pedido si no está,
#                                 «Otros mercados» y al final «Total»
#   avance_anterior               qué parte de su total llevaba la temporada anterior a esta fecha
avance_temporada <- function(hist, especie, mercado = NULL, ultimo = max(hist$mes), top = 6) {
  desde <- inicio_temporada(especie, ultimo)
  d <- hist[hist$especie == especie, ]
  act <- d[d$mes >= desde & d$mes <= ultimo, ]
  ant <- d[d$mes >= desde %m-% months(12) & d$mes <= ultimo %m-% months(12), ]
  ant_total <- sum(d$kilos[d$mes >= desde %m-% months(12) & d$mes < desde])
  if (sum(act$kilos) + sum(ant$kilos) == 0) return(NULL)

  ka <- tapply(act$kilos, act$mercado, sum)
  kb <- tapply(ant$kilos, ant$mercado, sum)
  mercados <- union(names(ka), names(kb))
  t <- data.frame(mercado = mercados,
                  actual = unname(ifelse(is.na(ka[mercados]), 0, ka[mercados])),
                  anterior = unname(ifelse(is.na(kb[mercados]), 0, kb[mercados])))
  t <- t[order(-t$actual, -t$anterior), ]
  mostrar <- unique(c(head(t$mercado, top), intersect(mercado, t$mercado)))
  resto <- t[!t$mercado %in% mostrar, ]
  t <- t[t$mercado %in% mostrar, ]
  if (nrow(resto)) t <- rbind(t, data.frame(mercado = "Otros mercados", actual = sum(resto$actual), anterior = sum(resto$anterior)))
  t <- rbind(t, data.frame(mercado = "Total", actual = sum(act$kilos), anterior = sum(ant$kilos)))
  t$variacion <- ifelse(t$anterior >= AVANCE_MIN_T * 1000, t$actual / t$anterior - 1, NA)
  rownames(t) <- NULL

  list(temporada = nombre_temporada(desde), desde = desde, hasta = ultimo,
       odepa = sort(unique(act$mes[act$fuente == "ODEPA"])),
       tabla = t,
       avance_anterior = if (ant_total > 0) sum(ant$kilos) / ant_total else NA)
}
