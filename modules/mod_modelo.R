# Módulo: qué tan confiable es el modelo ---------------------------------------------
# Muestra la validación realista (R/validacion.R): pronósticos hechos desde varios
# momentos del pasado, igual que en el dashboard, comparados con lo que ocurrió.

mod_modelo_ui <- function(id) {
  ns <- NS(id)
  tagList(
    div(class = "panel-grafico",
        tags$h4("¿Qué tan bien predice?"),
        uiOutput(ns("resumen")),
        tags$h4(class = "subtitulo-panel", "Error según cuánto se anticipa"),
        tags$p(class = "nota", "Error promedio del precio estimado, ponderado por volumen. Se compara con dos reglas",
               "simples: suponer el mismo precio del mismo mes del año anterior, y repetir el último precio conocido."),
        tableOutput(ns("por_plazo"))),
    fluidRow(
      column(7, div(class = "panel-grafico",
                    tags$h4("Valor final vs. estimado: mes actual y siguiente (US$/kg)"),
                    tags$p(class = "nota", "Cada punto es una estimación hecha en las pruebas, comparada con el valor final",
                           "(FOB ajustado con el valor final de ODEPA en cada mercado). Mientras más cerca de la diagonal, mejor."),
                    highcharter::highchartOutput(ns("dispersion"), height = "380px"))),
      column(5, div(class = "panel-grafico",
                    tags$h4("Qué variables pesan más"),
                    tags$p(class = "nota", "Importancia por permutación: cuánto empeora el modelo si se desordena la variable."),
                    highcharter::highchartOutput(ns("importancia"), height = "380px")))
    ),
    div(class = "panel-grafico",
        tags$h4("Error por especie: mes actual y siguiente"),
        tableOutput(ns("por_especie")))
  )
}

NOMBRES_VARIABLES <- c(
  especie = "Especie", mercado = "Mercado", mes_num = "Mes del año",
  precio_ultimo = "Último precio observado", meses_desde_ultimo = "Meses desde el último precio",
  precio_hace_12 = "Precio mismo mes año anterior", kilos_log = "Volumen del mes",
  tc = "Dólar observado"
)

mod_modelo_server <- function(id, obj) {
  moduleServer(id, function(input, output, session) {
    v <- obj$validacion
    pct <- function(x, d = 1) paste0(fmt_num(x, d), "%")

    output$resumen <- renderUI({
      req(v)
      tagList(
        tags$p(
          "Para medirlo como se usa, se simuló el dashboard desde", tags$b(v$n_origenes), "momentos del pasado",
          paste0("(", fmt_mes(v$origenes[1]), " a ", fmt_mes(v$origenes[2]), "):"),
          "en cada uno se entrenó el modelo solo con los datos disponibles a esa fecha, se pronosticaron los",
          "12 meses siguientes sin conocer el volumen real, y se compararon", tags$b(fmt_num(v$n, 0)),
          "estimaciones con el valor final de esos meses."),
        tags$ul(class = "lista-hallazgos",
          tags$li(tags$b(paste0("Hacia adelante, el error típico es de ", pct(v$error_adelante, 0), ".")),
                  "Suponer el precio del año anterior da", pct(v$error_adelante_anio_anterior, 0),
                  "— úsalo como precio de referencia, no como certeza."),
          tags$li(tags$b("Desde el segundo mes, la estimación promedia el modelo con el precio del año anterior."),
                  "Más allá del mes siguiente el modelo solo no superaba a esa regla simple; de los modelos",
                  "probados, el promedio de ambos fue el que menos se equivocó en esos plazos."),
          tags$li(tags$b(paste0("El rango probable acierta ", pct(v$cobertura_calibrada, 0), " de las veces")),
                  "(objetivo: 80%), medido en temporadas que no se usaron para calibrarlo.",
                  "Sin calibrar acertaba", paste0(pct(v$cobertura_sin_calibrar, 0), ".")),
          tags$li(tags$b("No anticipa quiebres de mercado."),
                  "La caída del precio de la cereza en China en la temporada 2025–26 quedó fuera de los rangos:",
                  "en esa combinación el rango es menos confiable. Cada estimación muestra el error típico de su fruta y mercado."),
          tags$li(tags$b("Todo se mide contra el valor final, no contra lo declarado."),
                  "El valor final es el FOB de cada mercado ajustado con lo que registra ODEPA, que incorpora los",
                  "Informes de Variación de Valor. En kiwi, manzana, pera, palta, mandarina y durazno el modelo aprende",
                  "de ese valor final; en cereza, uva, ciruela, arándano y limón aprende de lo declarado, porque en",
                  "pruebas desde 2017 así se equivocaba menos, pero su rango se calibra contra el valor final. En las",
                  "pruebas, los últimos meses antes de cada fecha usan el factor de ajuste típico, porque en ese",
                  "momento el valor final aún no existía. Es una vara más exigente que el promedio nacional: medido así,",
                  "el modelo anterior (ajuste nacional del Banco Central) se equivocaba 18,0%.")))
    })

    output$por_plazo <- renderTable({
      req(v)
      p <- v$por_plazo
      data.frame(`Qué se estima` = as.character(p$plazo), Estimaciones = fmt_num(p$n, 0),
                 `Estimación del dashboard` = pct(p$modelo), `Precio del año anterior` = pct(p$anio_anterior),
                 `Último precio conocido` = pct(p$ultimo_precio),
                 `Más cerca que el año anterior en` = paste0(fmt_num(p$gana, 0), "% de los casos"), check.names = FALSE)
    }, striped = TRUE, align = "lrrrrr")

    output$dispersion <- highcharter::renderHighchart({
      req(v)
      d <- v$cerca
      lim <- c(0, max(c(d$fob_kg, d$p50)) * 1.05)
      grafico_base(titulo_y = "Estimado (US$/kg)", titulo_x = "Valor final (US$/kg)", leyenda = FALSE) |>
        highcharter::hc_xAxis(min = 0, max = lim[2]) |>
        highcharter::hc_yAxis(min = 0, max = lim[2]) |>
        highcharter::hc_tooltip(shared = FALSE, headerFormat = "",
                                pointFormat = "{point.nombre}<br/>Valor final: US$ {point.x:,.2f} · Estimado: US$ {point.y:,.2f}") |>
        highcharter::hc_add_series(type = "scatter", name = "Estimaciones", color = color_alfa(PALETA[1], 0.7),
                                   marker = list(radius = 4, symbol = "circle", lineColor = "#ffffff", lineWidth = 1),
                                   data = puntos(x = d$fob_kg, y = d$p50,
                                                 nombre = paste0(d$especie, " · ", d$mercado, " · ", fmt_mes(d$mes)))) |>
        # Diagonal: estimado = real
        highcharter::hc_add_series(type = "line", name = "Diagonal", data = list(list(lim[1], lim[1]), list(lim[2], lim[2])),
                                   color = COLOR_TEXTO_2, lineWidth = 1, dashStyle = "Dash",
                                   marker = list(enabled = FALSE), enableMouseTracking = FALSE)
    })

    output$importancia <- highcharter::renderHighchart({
      imp <- obj$importancia
      d <- data.frame(var = unname(NOMBRES_VARIABLES[names(imp)]), valor = as.numeric(imp))
      # Barras horizontales: la grilla va en el eje de valores, no en las categorías
      grafico_base(titulo_y = "Aumento del error al permutar", leyenda = FALSE, zoom = FALSE) |>
        highcharter::hc_xAxis(categories = d$var, lineWidth = 1) |>
        highcharter::hc_tooltip(shared = FALSE, headerFormat = "", pointFormat = "{point.category}: {point.y:,.3f}") |>
        highcharter::hc_plotOptions(bar = list(pointPadding = 0.15, groupPadding = 0.1, borderWidth = 0)) |>
        highcharter::hc_add_series(type = "bar", name = "Importancia", data = d$valor, color = PALETA[1])
    })

    output$por_especie <- renderTable({
      req(v)
      t <- v$por_especie |>
        dplyr::transmute(Especie = especie, Estimaciones = fmt_num(n, 0),
                         `Error del modelo` = pct(error),
                         `Error con el precio del año anterior` = pct(error_anio_anterior))
      s <- sesgo_especie(v$historial)
      if (!is.null(s)) {
        i <- match(t$Especie, s$especie)
        t$`Valor central frente al valor final` <- ifelse(is.na(i), "", paste0(
          ifelse(s$mediana[i] < 0, "−", "+"), fmt_num(abs(s$mediana[i]) * 100, 0), "%",
          ifelse(is.na(s$lado[i]), "", paste(", suele quedar", s$lado[i]))))
      }
      t
    }, striped = TRUE, align = function() if (is.null(sesgo_especie(v$historial))) "lrrr" else "lrrrr")
  })
}
