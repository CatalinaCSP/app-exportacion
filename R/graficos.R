# Estilo común de los gráficos ---------------------------------------------------
# Paleta categórica de referencia (orden fijo, validado para daltonismo en
# series adyacentes). El color sigue a la entidad (mercado), nunca al ranking.
PALETA <- c("#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647")
COLOR_TEXTO <- "#191919"
COLOR_TEXTO_2 <- "#666666"
COLOR_GRILLA <- "#e7e7e7"
COLOR_EJE <- "#c2c2c2"
COLOR_OTROS <- "#9c9c9c"
FUENTE <- "Inter, system-ui, -apple-system, Segoe UI, sans-serif"

# Colores de la interfaz (no de los datos), los de la marca exportadora: verde hoja
# profundo, acento verde y fondo crema. Se usan en el tema de Bootstrap;
# www/css/estilos.css repite los mismos valores como variables CSS.
COLOR_MARCA  <- "#14361f"
COLOR_ACENTO <- "#2e7d32"
COLOR_FONDO  <- "#faf7f0"

COLORES_MERCADO <- c(setNames(rep_len(PALETA, length(MERCADOS)), names(MERCADOS)), "Otros" = COLOR_OTROS)

# Con más de 20 mercados no alcanza un color fijo por mercado: en el Histórico el color
# sigue el orden de los mercados elegidos (el 1.º azul, el 2.º naranja...), así los que
# se comparan nunca comparten color. "Otros" siempre gris.
color_seleccion <- function(mercado, seleccion) {
  i <- match(mercado, seleccion)
  ifelse(mercado == "Otros", COLOR_OTROS, ifelse(is.na(i), COLOR_OTROS, PALETA[(i - 1) %% length(PALETA) + 1]))
}

# Identidad de cada fruta: color e ícono ------------------------------------------
# El color se usa cuando el gráfico muestra UNA especie-mercado (pestaña Estimación);
# donde se comparan mercados (Histórico) el color sigue al mercado. Todos los colores
# tienen contraste >= 3:1 sobre blanco (líneas de 2px legibles). Íconos: emoji de
# fruta (escapes Unicode, para no depender de la codificación del archivo); la
# ciruela no tiene emoji y lleva un SVG propio.
SVG_CIRUELA <- paste0(
  '<svg class="svg-fruta" viewBox="0 0 32 32" width="1em" height="1em" aria-hidden="true">',
  '<path d="M16 9.5c-6.4 0-10.8 4.5-10.8 10.3S9.9 30 16 30s10.8-4.4 10.8-10.2S22.4 9.5 16 9.5z" fill="#7a2a6b"/>',
  '<path d="M16.5 11.5c-.8 5.5 0 12 1.8 17.5" stroke="#5a1a4e" stroke-width="1.3" fill="none" opacity=".55"/>',
  '<ellipse cx="11" cy="17" rx="2.2" ry="3.6" fill="#ffffff" opacity=".28"/>',
  '<path d="M16 10.5c0-3.2 1.1-5.3 3.2-6.8" stroke="#5b3a1e" stroke-width="1.7" fill="none" stroke-linecap="round"/>',
  '<path d="M18.6 6.2c3-3.1 7.1-2.6 8.6-1-2.1 2.9-5.6 3.7-8.6 1z" fill="#4c9a2a"/></svg>')

FRUTAS <- list(
  "Manzana"            = list(color = "#d7263d", icono = "\U0001F34E"),
  "Uva de mesa"        = list(color = "#7b3fa0", icono = "\U0001F347"),
  "Cereza"             = list(color = "#9e1b32", icono = "\U0001F352"),
  "Kiwi"               = list(color = "#5f8a1c", icono = "\U0001F95D"),
  "Mandarina"          = list(color = "#e06900", icono = "\U0001F34A"),
  "Ciruela"            = list(color = "#9c2f6f", icono = NA_character_),
  "Palta"              = list(color = "#2f6b2f", icono = "\U0001F951"),
  "Pera"               = list(color = "#8c8a12", icono = "\U0001F350"),
  "Durazno y nectarín" = list(color = "#de6239", icono = "\U0001F351"),
  "Arándano"           = list(color = "#3f51b5", icono = "\U0001FAD0"),
  "Limón"              = list(color = "#b38b00", icono = "\U0001F34B")
)

color_especie <- function(especie) {
  f <- FRUTAS[[especie]]
  if (is.null(f)) PALETA[1] else f$color
}

# HTML del ícono (texto, para incrustarlo también en el selector de especies)
icono_html <- function(especie) {
  f <- FRUTAS[[especie]]
  if (is.null(f)) return("")
  if (is.na(f$icono)) paste0('<span class="icono-fruta">', SVG_CIRUELA, '</span>')
  else paste0('<span class="icono-fruta" aria-hidden="true">', f$icono, '</span>')
}
icono_especie <- function(especie, clase = NULL) {
  htmltools::span(class = paste(c("contenedor-icono", clase), collapse = " "), htmltools::HTML(icono_html(especie)))
}

# Selector de especies con el ícono de cada fruta junto al nombre
selector_especie <- function(id, especies, width = NULL) {
  mapa <- jsonlite::toJSON(lapply(stats::setNames(especies, especies), icono_html), auto_unbox = TRUE)
  fila <- sprintf("function(d, esc) { var m = %s; return '<div class=\"opcion-fruta\">' + (m[d.value] || '') + '<span>' + esc(d.label) + '</span></div>'; }", mapa)
  shiny::selectizeInput(id, "Especie", choices = especies, width = width,
                        options = list(render = I(sprintf("{option: %s, item: %s}", fila, fila))))
}

# Gráficos con highcharter ---------------------------------------------------------
# Textos de Highcharts en español y formato chileno de números (coma decimal, punto
# de miles): se aplican en cada gráfico, así los tooltips con {point.y:,.2f} salen bien.
LANG_HC <- list(
  locale = "es-CL",  # Highcharts 12 formatea fechas con Intl según el locale
  decimalPoint = ",", thousandsSep = ".", loading = "Cargando...", noData = "Sin datos",
  months = c("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
             "septiembre", "octubre", "noviembre", "diciembre"),
  shortMonths = c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"),
  weekdays = c("domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"),
  resetZoom = "Quitar zoom"
)

# Gráfico base con el estilo común. `x_fecha`: eje x de fechas (meses); `zoom`:
# arrastrar sobre el gráfico acerca el eje x.
grafico_base <- function(titulo_y = NULL, titulo_x = NULL, leyenda = TRUE, x_fecha = FALSE, zoom = TRUE) {
  eje <- list(lineColor = COLOR_EJE, tickColor = COLOR_EJE, gridLineColor = COLOR_GRILLA,
              labels = list(style = list(color = COLOR_TEXTO_2, fontSize = "12px")),
              title = list(style = list(color = COLOR_TEXTO_2, fontSize = "12px", fontWeight = "normal")))
  # Grilla solo horizontal (recesiva); el eje x lleva solo su línea base
  eje_x <- utils::modifyList(eje, list(gridLineWidth = 0, lineWidth = 1, title = list(text = titulo_x),
                                       type = if (x_fecha) "datetime" else "linear"))
  eje_y <- utils::modifyList(eje, list(gridLineWidth = 1, lineWidth = 0, title = list(text = titulo_y)))
  hc <- highcharter::highchart(hc_opts = list(xAxis = eje_x, yAxis = eje_y)) |>
    highcharter::hc_chart(style = list(fontFamily = FUENTE, color = COLOR_TEXTO),
                          backgroundColor = "transparent", spacing = c(if (leyenda) 4 else 12, 16, 8, 8),
                          animation = list(duration = 250), zoomType = if (zoom) "x" else "") |>
    highcharter::hc_title(text = NULL) |>
    highcharter::hc_credits(enabled = FALSE) |>
    highcharter::hc_exporting(enabled = FALSE) |>
    highcharter::hc_tooltip(shared = TRUE, backgroundColor = "#ffffff", borderColor = COLOR_GRILLA,
                            borderRadius = 6, shadow = FALSE,
                            style = list(color = COLOR_TEXTO, fontSize = "12px"),
                            dateTimeLabelFormats = list(month = "%b %Y", day = "%b %Y")) |>
    # Leyenda arriba a la izquierda: se lee antes que el gráfico
    highcharter::hc_legend(enabled = leyenda, align = "left", verticalAlign = "top", x = 40,
                           itemStyle = list(color = COLOR_TEXTO_2, fontSize = "12px", fontWeight = "normal"),
                           itemHiddenStyle = list(color = COLOR_EJE)) |>
    # Sin etiquetas sobre las líneas (ya está la leyenda) y sin tope de puntos como
    # objetos {x, y, ...} (Highcharts no dibuja más de 1000 si no se quita el tope)
    highcharter::hc_plotOptions(series = list(animation = list(duration = 250), label = list(enabled = FALSE),
                                              turboThreshold = 0,
                                              states = list(inactive = list(opacity = 0.6))))
  hc$x$conf_opts$lang <- utils::modifyList(hc$x$conf_opts$lang, LANG_HC)
  hc
}

# Fecha -> milisegundos UTC (lo que usa Highcharts en un eje datetime)
ms <- function(fecha) as.numeric(as.Date(fecha)) * 86400000

# Color con transparencia, p. ej. para el relleno de una banda
color_alfa <- function(col, alfa) {
  v <- grDevices::col2rgb(col)
  sprintf("rgba(%d,%d,%d,%.2f)", v[1], v[2], v[3], alfa)
}

# Puntos de una serie como lista de objetos {x, y, ...}: una columna por atributo, un
# elemento por punto. Los NA viajan como null (Highcharts corta la línea ahí). Un
# atributo puede ser una lista con un elemento por punto (p. ej. marker).
puntos <- function(...) {
  cols <- list(...)
  n <- length(cols[[1]])
  if (n == 0) return(list())
  lapply(seq_len(n), function(i) lapply(cols, function(v) if (is.list(v)) v[[i]] else unname(v[i])))
}

# Gráficos actualizados por proxy ---------------------------------------------------
# Patrón: el gráfico se dibuja una sola vez, con series vacías de id fijo, y después
# solo se le cambian datos y estilo desde el servidor (highchartProxy). Así no se
# recrea el gráfico en el navegador ni se reconstruye la figura en R.

# Avisa a Shiny que el gráfico ya existe en el navegador: queda en input$<id>_listo
# (dentro de un módulo, input$<id sin namespace>_listo). Los observadores que lo
# actualizan esperan esta señal; antes de ella sus mensajes se perderían.
avisar_listo <- function(hc) {
  htmlwidgets::onRender(hc, "function(el) { Shiny.setInputValue(el.id + '_listo', Date.now()); }")
}

# Cambia varias series con un solo chart.update (un único redibujo). `series` es una
# lista con un elemento por serie, cada uno con su `id` y las opciones a cambiar,
# p. ej. list(list(id = "s0", data = puntos(...), visible = TRUE), ...). Las series
# que no aparecen quedan como estaban. El mensaje se envía apenas se llama: con
# observadores de prioridad alta, el gráfico se actualiza antes que tablas y tarjetas.
actualizar_series <- function(id, session, series) {
  # highchartProxy no agrega el namespace del módulo (plotlyProxy sí): se agrega aquí
  highcharter::highchartProxy(session$ns(id), session) |>
    highcharter::hcpxy_update(series = unname(series))
}

# Completa con NA los meses sin dato entre el primero y el último, para que las
# líneas se corten (Highcharts no une puntos nulos) en vez de unir temporadas.
completar_meses <- function(d, hasta = NULL) {
  if (is.null(d) || nrow(d) == 0) return(d)
  todos <- data.frame(mes = seq(min(d$mes), if (is.null(hasta)) max(d$mes) else hasta, by = "month"))
  dplyr::left_join(todos, d, by = "mes")
}

fmt_num <- function(x, d = 2) formatC(x, format = "f", digits = d, big.mark = ".", decimal.mark = ",")
fmt_mes <- function(x) {
  m <- c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic")
  paste(m[lubridate::month(x)], lubridate::year(x))
}
