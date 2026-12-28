# Módulo: precios y volúmenes históricos -------------------------------------------

mod_historico_ui <- function(id, hist) {
  ns <- NS(id)
  especies <- hist |> dplyr::count(especie, wt = kilos, sort = TRUE) |> dplyr::pull(especie)
  anios <- range(lubridate::year(hist$mes))
  tagList(
    div(class = "fila-filtros",
        selector_especie(ns("especie"), especies, width = "240px"),
        selectizeInput(ns("mercados"), "Mercados", choices = names(COLORES_MERCADO), multiple = TRUE,
                       width = "420px", options = list(plugins = list("remove_button"))),
        sliderInput(ns("anios"), "Años", min = anios[1], max = anios[2],
                    value = c(max(anios[1], anios[2] - 5), anios[2]), sep = "", step = 1, width = "260px"),
        radioButtons(ns("tipo_precio"), "Precio", inline = TRUE,
                     choices = c("Ajustado (valor final)" = "ajustado", "Declarado en Aduanas" = "declarado"))),
    uiOutput(ns("nota_ajuste")),
    fluidRow(
      column(7, div(class = "panel-grafico",
                    tags$h4("Precio FOB mensual (US$/kg)"),
                    highcharter::highchartOutput(ns("precio"), height = "360px"))),
      column(5, div(class = "panel-grafico",
                    tags$h4("Perfil de temporada: precio FOB promedio por mes (US$/kg)"),
                    highcharter::highchartOutput(ns("temporada"), height = "360px")))
    ),
    div(class = "panel-grafico",
        tags$h4("Volumen exportado (toneladas por mes)"),
        highcharter::highchartOutput(ns("volumen"), height = "300px")),
    div(class = "panel-grafico",
        tags$h4("Precio por variedad (US$/kg)"),
        uiOutput(ns("nota_variedad")),
        uiOutput(ns("panel_variedad"))),
    div(class = "panel-grafico",
        tags$h4("Competencia en la Unión Europea"),
        tags$p(class = "nota", "Lo que la Unión Europea importa cada mes desde Chile y sus principales competidores",
               "de fuera de la UE (Eurostat). El precio es el valor de aduana en la frontera de la UE, en euros por kilo:",
               "sirve para comparar orígenes entre sí, no con el FOB chileno en dólares. No incluye al Reino Unido."),
        uiOutput(ns("nota_competencia")),
        fluidRow(
          column(6, tags$h5("Toneladas por origen"), highcharter::highchartOutput(ns("comp_volumen"), height = "320px")),
          column(6, tags$h5("Precio por origen (€/kg)"), highcharter::highchartOutput(ns("comp_precio"), height = "320px")))),
    div(class = "panel-grafico",
        tags$h4("Datos mensuales"),
        DT::DTOutput(ns("tabla")))
  )
}

mod_historico_server <- function(id, hist, imp = NULL, var = NULL) {
  moduleServer(id, function(input, output, session) {
    # Mercados de cada especie ordenados por volumen, armados una vez por sesión
    mercados_de <- lapply(split(hist, hist$especie), function(d)
      ordenar_mercados(tapply(d$kilos, d$mercado, sum)))

    # Mercados vigentes. Al cambiar la especie se fijan aquí mismo, sin esperar a que el
    # navegador devuelva el selector: los gráficos saltan directo a la selección nueva.
    mercados_sel <- reactiveVal(NULL)

    observeEvent(input$especie, {
      m <- mercados_de[[input$especie]]
      mercados_sel(utils::head(m, 3))
      updateSelectizeInput(session, "mercados", choices = m, selected = utils::head(m, 3))
    }, priority = 20)  # antes que los gráficos (prioridad 10)

    observeEvent(input$mercados, mercados_sel(input$mercados), ignoreNULL = FALSE, ignoreInit = TRUE)

    datos <- reactive({
      req(mercados_sel())
      hist |>
        dplyr::filter(especie == input$especie, mercado %in% mercados_sel(),
                      lubridate::year(mes) >= input$anios[1], lubridate::year(mes) <= input$anios[2])
    })

    # Los tres gráficos se dibujan una sola vez, con una serie fija por mercado (id
    # "s1", "s2"... en el orden de COLORES_MERCADO). Al cambiar los filtros solo se
    # actualizan datos, visibilidad y color vía highchartProxy; el color sigue el orden de
    # los mercados elegidos (color_seleccion()), igual en los tres gráficos.
    mercados <- names(COLORES_MERCADO)
    ids <- paste0("s", seq_along(mercados))
    meses_temp <- c(7:12, 1:6)  # temporada julio-junio, como se ordena la fruta chilena
    etiquetas <- c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic")

    # Filas filtradas; sin mercados elegidos, ninguna (los gráficos quedan vacíos).
    # fob y fob_kg pasan a ser el valor final (ajustado) o el declarado en los DUS,
    # según el botón (el dataset guarda en fob_kg el precio del que aprende el modelo)
    declarado <- reactive(identical(input$tipo_precio, "declarado"))
    con_precio <- function(d) {
      if (!"fob_final" %in% names(d)) return(d)
      if (declarado()) { d$fob <- d$fob_declarado; d$fob_kg <- d$fob_kg_declarado }
      else { d$fob <- d$fob_final; d$fob_kg <- d$fob_kg_final }
      d
    }
    filtrados <- reactive(con_precio(if (length(mercados_sel())) datos() else hist[0, ]))

    output$nota_ajuste <- renderUI({
      ajustada <- especie_ajustada(input$especie)
      texto <- if (!ajustada) {
        "No hay serie de ODEPA guardada: el precio es el declarado en Aduanas."
      } else if (declarado()) {
        "Precio tal como se declaró al embarcar (DUS). En consignación es una estimación del exportador."
      } else {
        paste("Precio ajustado con el valor final que registra ODEPA en cada mercado (incluye los Informes de",
              "Variación de Valor). Los últimos 6 meses usan un ajuste típico: ODEPA aún no tiene su valor final.")
      }
      tags$p(class = "nota nota-filtros", texto)
    })

    # Una serie vacía e invisible por mercado
    series_vacias <- function(hc, tipo, formato, ...) {
      for (i in seq_along(mercados)) {
        hc <- highcharter::hc_add_series(hc, id = ids[i], name = mercados[i], type = tipo, data = list(),
                                         color = COLORES_MERCADO[[i]], visible = FALSE, showInLegend = FALSE,
                                         tooltip = list(pointFormat = formato), ...)
      }
      hc
    }
    # Actualización de todas las series: `datos_de(m)` da los puntos de un mercado
    actualizar <- function(id, datos_de) {
      actualizar_series(id, session, lapply(seq_along(mercados), function(i) {
        d <- datos_de(mercados[i])
        hay <- any(!is.na(vapply(d, function(p) as.numeric(p$y), numeric(1))))  # algún precio o volumen
        list(id = ids[i], data = d, visible = hay, showInLegend = hay,
             color = color_seleccion(mercados[i], mercados_sel()))
      }))
    }
    fila_tooltip <- function(texto) paste0('<span style="color:{point.color}">\u25CF</span> {series.name}: ', texto, "<br/>")

    output$precio <- highcharter::renderHighchart({
      grafico_base(titulo_y = "US$/kg", x_fecha = TRUE) |>
        series_vacias("line", fila_tooltip("US$ {point.y:,.2f}/kg · {point.t}"),
                      lineWidth = 2, marker = list(enabled = FALSE)) |>
        avisar_listo()
    })

    observe({
      req(input$precio_listo)
      d <- filtrados()
      actualizar("precio", function(m) {
        dm <- completar_meses(d[d$mercado == m, c("mes", "fob_kg", "kilos")])  # corta líneas entre temporadas
        if (is.null(dm) || nrow(dm) == 0) return(list())
        puntos(x = ms(dm$mes), y = dm$fob_kg,
               t = ifelse(is.na(dm$kilos), NA, paste0(fmt_num(dm$kilos / 1000, 0), " t")))
      })
    }, priority = 10)

    output$temporada <- highcharter::renderHighchart({
      hc <- grafico_base(titulo_y = "US$/kg") |>
        highcharter::hc_xAxis(categories = etiquetas[meses_temp])
      for (i in seq_along(mercados)) {
        hc <- highcharter::hc_add_series(hc, id = ids[i], name = mercados[i], type = "line", data = list(),
                                         color = COLORES_MERCADO[[i]], visible = FALSE, showInLegend = FALSE,
                                         lineWidth = 2, marker = list(enabled = TRUE, radius = 4, symbol = "circle"),
                                         tooltip = list(pointFormat = fila_tooltip("US$ {point.y:,.2f}/kg ({point.n} temporadas)")))
      }
      avisar_listo(hc)
    })

    observe({
      req(input$temporada_listo)
      d <- filtrados() |>
        dplyr::mutate(mes_num = lubridate::month(mes)) |>
        dplyr::group_by(mercado, mes_num) |>
        dplyr::summarise(fob_kg = sum(fob) / sum(kilos), anios = dplyr::n(), .groups = "drop")
      d$orden <- match(d$mes_num, meses_temp)
      actualizar("temporada", function(m) {
        dm <- dplyr::left_join(data.frame(orden = 1:12), d[d$mercado == m, ], by = "orden")
        puntos(x = dm$orden - 1, y = dm$fob_kg, n = dm$anios)
      })
    }, priority = 10)

    output$volumen <- highcharter::renderHighchart({
      grafico_base(titulo_y = "toneladas", x_fecha = TRUE) |>
        highcharter::hc_plotOptions(column = list(stacking = "normal", borderColor = "#ffffff", borderWidth = 1,
                                                  pointPadding = 0, groupPadding = 0.08)) |>
        highcharter::hc_yAxis(stackLabels = list(enabled = FALSE)) |>
        series_vacias("column", fila_tooltip("{point.y:,.0f} t")) |>
        avisar_listo()
    })

    observe({
      req(input$volumen_listo)
      d <- filtrados()
      actualizar("volumen", function(m) {
        dm <- d[d$mercado == m, ]
        puntos(x = ms(dm$mes), y = dm$kilos / 1000)
      })
    }, priority = 10)

    # Competencia en la UE (Eurostat): orígenes principales de la especie más Chile, en
    # los años elegidos. Se redibuja entero al cambiar la especie o los años (son pocos datos).
    competencia <- reactive({
      req(input$especie, input$anios)
      if (is.null(imp)) return(NULL)
      o <- origenes_principales(imp, input$especie)
      x <- imp[imp$especie == input$especie & imp$origen %in% o &
                 lubridate::year(imp$mes) >= input$anios[1] & lubridate::year(imp$mes) <= input$anios[2], ]
      if (nrow(x) == 0) return(NULL)
      x$orden <- match(x$origen, o)
      x[order(x$orden, x$mes), ]
    })
    color_origen <- function(origenes) {
      otros <- PALETA[c(1, 2, 4, 5, 7, 8, 3)]
      k <- cumsum(origenes != "CL")
      ifelse(origenes == "CL", COLOR_ACENTO, otros[(k - 1) %% length(otros) + 1])
    }

    output$nota_competencia <- renderUI({
      if (is.null(imp)) return(tags$p(class = "nota", "Sin datos de Eurostat todavía (se bajan con scripts/actualizar_todo.R)."))
      if (identical(input$especie, "Cereza")) tags$p(class = "nota",
        "La cereza chilena casi no va a Europa: su competencia está en China (Nueva Zelanda, Australia y Argentina), que Eurostat no cubre.")
    })

    grafico_competencia <- function(tipo) {
      x <- competencia()
      hc <- grafico_base(titulo_y = if (tipo == "volumen") "toneladas" else "€/kg", x_fecha = TRUE)
      if (is.null(x)) return(hc)
      if (tipo == "volumen") hc <- highcharter::hc_plotOptions(hc, column = list(
        stacking = "normal", borderColor = "#ffffff", borderWidth = 1, pointPadding = 0, groupPadding = 0.08))
      origenes <- unique(x$origen)
      cols <- color_origen(origenes)
      for (i in seq_along(origenes)) {
        xi <- x[x$origen == origenes[i], ]
        if (tipo == "volumen") {
          hc <- highcharter::hc_add_series(hc, name = xi$nombre[1], type = "column", color = cols[i],
                                           data = puntos(x = ms(xi$mes), y = xi$toneladas),
                                           tooltip = list(pointFormat = "{series.name}: {point.y:,.0f} t<br/>"))
        } else {
          # Precio solo en meses con al menos 20 t (como en el panel de Aduanas)
          xi <- completar_meses(data.frame(mes = xi$mes, fob_kg = ifelse(xi$toneladas >= 20, xi$valor_eur / (xi$toneladas * 1000), NA),
                                           kilos = xi$toneladas * 1000))
          hc <- highcharter::hc_add_series(hc, name = origenes_nombre(x, origenes[i]), type = "line", color = cols[i],
                                           lineWidth = if (origenes[i] == "CL") 3 else 2, marker = list(enabled = FALSE),
                                           data = puntos(x = ms(xi$mes), y = xi$fob_kg),
                                           tooltip = list(pointFormat = "{series.name}: € {point.y:,.2f}/kg<br/>"))
        }
      }
      hc
    }
    origenes_nombre <- function(x, o) x$nombre[match(o, x$origen)]
    output$comp_volumen <- highcharter::renderHighchart(grafico_competencia("volumen"))
    output$comp_precio  <- highcharter::renderHighchart(grafico_competencia("precio"))

    # Precio por variedad (ODEPA): la especie, mercados y años elegidos, sumando los
    # mercados. Siempre el FOB de ODEPA (valor final; los últimos meses, provisorio), no
    # cambia con el botón «Declarado en Aduanas». Se redibuja entero (son pocos datos).
    variedades <- reactive({
      req(input$especie, input$anios)
      if (is.null(var) || input$especie %in% SIN_VARIEDAD || !length(mercados_sel())) return(NULL)
      x <- var[var$especie == input$especie & var$mercado %in% mercados_sel() &
                 lubridate::year(var$mes) >= input$anios[1] & lubridate::year(var$mes) <= input$anios[2], ]
      if (nrow(x) == 0) return(NULL)
      x |>
        dplyr::group_by(variedad, mes) |>
        dplyr::summarise(kilos = sum(kilos), fob = sum(fob), provisorio = any(provisorio), .groups = "drop") |>
        as.data.frame()
    })
    # Variedades por volumen, con «Otras variedades» al final
    orden_variedades <- function(x) {
      k <- tapply(x$kilos, x$variedad, sum)
      v <- names(sort(k, decreasing = TRUE))
      c(setdiff(v, OTRAS_VARIEDADES), intersect(OTRAS_VARIEDADES, v))
    }

    output$nota_variedad <- renderUI({
      req(input$especie)
      if (is.null(var)) return(tags$p(class = "nota", "Aún no hay datos por variedad (se bajan del boletín de ODEPA con scripts/actualizar_todo.R)."))
      if (input$especie %in% SIN_VARIEDAD) return(tags$p(class = "nota", paste0(
        "El código arancelario no distingue variedades de ", tolower(input$especie),
        ": ODEPA y Aduanas registran toda la ", tolower(input$especie), " junta.")))
      tags$p(class = "nota",
        "FOB del Boletín de fruta de ODEPA por código arancelario, sumando los mercados elegidos: es el valor final",
        "(incluye los Informes de Variación de Valor), salvo en los últimos 6 meses, provisorios (puntos huecos).",
        "No cambia con el botón «Declarado en Aduanas». Solo meses con al menos 20 t de la variedad.",
        if (identical(input$especie, "Uva de mesa"))
          "«Otras variedades» incluye las variedades nuevas, que el código arancelario no distingue.",
        if (input$especie %in% c("Arándano", "Kiwi"))
          "En esta fruta el código solo distingue orgánico de convencional.")
    })

    output$panel_variedad <- renderUI({
      if (is.null(variedades())) return(NULL)
      tagList(highcharter::highchartOutput(session$ns("variedad_precio"), height = "340px"),
              tags$h5("Por temporada: diferencia con el precio de toda la especie"),
              DT::DTOutput(session$ns("variedad_tabla")))
    })

    output$variedad_precio <- highcharter::renderHighchart({
      x <- variedades()
      req(x)
      hc <- grafico_base(titulo_y = "US$/kg", x_fecha = TRUE)
      vs <- orden_variedades(x)
      for (i in seq_along(vs)) {
        xi <- x[x$variedad == vs[i], ]
        xi$fob_kg <- ifelse(xi$kilos >= LIMPIEZA$kilos_min_mes, xi$fob / xi$kilos, NA)
        xi <- completar_meses(xi[, c("mes", "fob_kg", "kilos", "provisorio")])
        col <- if (vs[i] == OTRAS_VARIEDADES) COLOR_OTROS else PALETA[(i - 1) %% length(PALETA) + 1]
        prov <- !is.na(xi$provisorio) & xi$provisorio
        hc <- highcharter::hc_add_series(hc, name = vs[i], type = "line", color = col, lineWidth = 2,
          marker = list(enabled = FALSE),
          data = puntos(x = ms(xi$mes), y = xi$fob_kg,
                        t = ifelse(is.na(xi$kilos), "", paste0(fmt_num(xi$kilos / 1000, 0), " t")),
                        p = ifelse(prov, " · provisorio, aún sin IVV", ""),
                        marker = lapply(prov, function(p) if (p) list(enabled = TRUE, radius = 4, fillColor = "#ffffff",
                                                                     lineWidth = 2, lineColor = col) else list(enabled = FALSE))),
          tooltip = list(pointFormat = paste0('<span style="color:{point.color}">\u25CF</span> {series.name}: ',
                                              "US$ {point.y:,.2f}/kg · {point.t}{point.p}<br/>")))
      }
      hc
    })

    # Por temporada (julio–junio) y variedad: toneladas, US$/kg y diferencia con la especie
    tabla_variedades <- reactive({
      x <- variedades()
      req(x)
      x$temporada <- temporada_jul(x$mes)
      esp <- x |> dplyr::group_by(temporada) |>
        dplyr::summarise(kg_especie = sum(fob) / sum(kilos), .groups = "drop")
      x |>
        dplyr::group_by(temporada, variedad) |>
        dplyr::summarise(toneladas = sum(kilos) / 1000, fob_kg = sum(fob) / sum(kilos),
                         provisorio = any(provisorio), .groups = "drop") |>
        dplyr::left_join(esp, by = "temporada") |>
        dplyr::mutate(diferencia = round(100 * (fob_kg / kg_especie - 1)),
                      orden = match(variedad, orden_variedades(x))) |>
        dplyr::arrange(dplyr::desc(temporada), orden) |>
        as.data.frame()
    })

    output$variedad_tabla <- DT::renderDT({
      d <- tabla_variedades() |>
        dplyr::transmute(Temporada = paste0(temporada, ifelse(provisorio, " (con meses provisorios)", "")),
                         Variedad = variedad, Toneladas = round(toneladas), `FOB US$/kg` = round(fob_kg, 2),
                         `Diferencia con la especie` = paste0(ifelse(diferencia > 0, "+", ""), diferencia, "%"))
      DT::datatable(d, rownames = FALSE, class = "table table-hover",
                    options = list(pageLength = 10, dom = "<'dt-arriba'f>rt<'dt-abajo'ip>",
                                   language = list(url = "//cdn.datatables.net/plug-ins/1.13.6/i18n/es-ES.json"))) |>
        DT::formatRound("FOB US$/kg", 2, mark = ".", dec.mark = ",") |>
        DT::formatRound("Toneladas", 0, mark = ".", dec.mark = ",")
    })

    output$tabla <- DT::renderDT({
      d <- datos() |>
        dplyr::arrange(dplyr::desc(mes), mercado) |>
        dplyr::transmute(Mes = format(mes, "%Y-%m"), Mercado = mercado,
                         `FOB ajustado US$/kg` = round(fob_kg_final, 2), `FOB declarado US$/kg` = round(fob_kg_declarado, 2),
                         Ajuste = ajuste, Toneladas = round(kilos / 1000),
                         `FOB ajustado miles US$` = round(fob_final / 1000),
                         `% a firme` = round(pct_firme * 100))
      archivo <- paste0("precio_fob_", gsub("[^a-z0-9]+", "_", tolower(iconv(input$especie, to = "ASCII//TRANSLIT"))))
      DT::datatable(d, rownames = FALSE, extensions = "Buttons", class = "table table-hover",
                    options = list(pageLength = 12, dom = "<'dt-arriba'Bf>rt<'dt-abajo'ip>",
                                   buttons = list(list(extend = "csv", text = "Descargar CSV", filename = archivo),
                                                  list(extend = "excel", text = "Descargar Excel", filename = archivo)),
                                   language = list(url = "//cdn.datatables.net/plug-ins/1.13.6/i18n/es-ES.json"))) |>
        # Formato chileno: punto de miles, coma decimal
        DT::formatRound(c("FOB ajustado US$/kg", "FOB declarado US$/kg"), 2, mark = ".", dec.mark = ",") |>
        DT::formatRound(c("Toneladas", "FOB ajustado miles US$", "% a firme"), 0, mark = ".", dec.mark = ",")
    }, server = FALSE)  # la tabla completa va al navegador: así CSV/Excel exportan todas las filas, no solo la página visible
  })
}
