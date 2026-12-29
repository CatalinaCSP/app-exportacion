# Módulo: precio de referencia de una especie-mercado-mes ----------------------------
# El volumen del mes no se pide al usuario: se probó que cambiarlo casi no mueve el
# precio estimado (el volumen mensual depende sobre todo del calendario de cosecha),
# así que ofrecerlo como "simulador" prometía algo que el modelo no hace. Se usa el
# volumen típico (mediana de ese mes en tres años) y se muestra como dato.

mod_prediccion_ui <- function(id, hist, obj) {
  ns <- NS(id)
  especies <- hist |> dplyr::count(especie, wt = kilos, sort = TRUE) |> dplyr::pull(especie)
  sidebarLayout(
    sidebarPanel(
      width = 3,
      div(class = "seccion", "Consulta"),
      selector_especie(ns("especie"), especies),
      selectInput(ns("mercado"), "Mercado de destino", choices = NULL),
      selectInput(ns("mes"), "Mes a estimar", choices = NULL),
      numericInput(ns("caja"), "Kilos por caja", value = caja_kg(especies[1]), min = 0.1, step = 0.1),
      div(class = "nota", "Para ver el precio por caja. Se propone el formato más común de la especie; cámbialo al tuyo. La estimación es por kilo neto."),
      div(class = "nota", paste0(
        texto_datos_hasta(hist), ". Los meses siguientes, aunque ya ",
        "hayan pasado, se estiman porque aún no se publican.")),
    ),
    mainPanel(
      width = 9,
      uiOutput(ns("aviso")),
      uiOutput(ns("tarjetas")),
      uiOutput(ns("variedades")),
      uiOutput(ns("avance")),
      # Calculadora opcional: del FOB al retorno, con los números de la propia liquidación
      tags$details(class = "panel-grafico calculadora",
        tags$summary(tags$h4("Calcula tu retorno (opcional)")),
        tags$p(class = "nota",
               "Del FOB a lo que recibe el productor. Escribe los números de tu liquidación o de tu contrato con la exportadora:",
               "las casillas vienen vacías porque los costos cambian mucho entre exportadoras, packings, calibres y variedades.",
               "Usa los kilos por caja de la barra lateral."),
        div(class = "calculadora-campos",
            numericInput(ns("ret_fob"), "FOB (US$/kg; vacío = el estimado)", value = NA, min = 0, step = 0.01),
            numericInput(ns("ret_comision"), "Comisión de la exportadora (% del FOB)", value = NA, min = 0, max = 100, step = 0.5),
            numericInput(ns("ret_materiales"), "Materiales y embalaje (US$/caja)", value = NA, min = 0, step = 0.05),
            numericInput(ns("ret_packing"), "Packing y frío (US$/caja)", value = NA, min = 0, step = 0.05),
            numericInput(ns("ret_flete"), "Flete a puerto (US$/caja)", value = NA, min = 0, step = 0.05),
            numericInput(ns("ret_otros"), "Otros costos (US$/caja)", value = NA, min = 0, step = 0.05),
            numericInput(ns("ret_exportable"), "Fruta exportable (% de lo entregado)", value = NA, min = 0, max = 100, step = 1)),
        uiOutput(ns("retorno"))),
      div(class = "panel-grafico",
          tags$h4(class = "titulo-con-icono", uiOutput(ns("titulo_grafico"), inline = TRUE)),
          tags$p(class = "nota", "Línea continua: precio FOB observado (ajustado con el valor final de ODEPA en kiwi, manzana, pera, palta, mandarina y durazno; declarado en el resto). Línea punteada y banda:",
                 "pronóstico de los próximos meses de temporada (valor central y rango probable, 8 de cada 10 casos).",
                 "Rombo: el mes seleccionado. El tamaño de cada punto indica el volumen del mes."),
          highcharter::highchartOutput(ns("grafico"), height = "400px")),
      uiOutput(ns("historial")),
      div(class = "panel-grafico",
          tags$h4("Datos que usa la estimación"),
          tableOutput(ns("detalle")),
          tags$p(class = "nota", paste0(
            "El precio de referencia es el del último mes con un volumen relevante: se ignoran ",
            "los envíos marginales (menos del ", LIMPIEZA$frac_relevante * 100,
            "% del mayor mes del último año), que suelen tener precios atípicos.")))
    )
  )
}

mod_prediccion_server <- function(id, hist, obj, pronosticos, var = NULL) {
  moduleServer(id, function(input, output, session) {
    ultimo_mes <- max(hist$mes)
    meses_futuros <- seq(ultimo_mes %m+% months(1), by = "month", length.out = 15)
    # Último dólar observado: el modelo lo usa como variable; no se pide al usuario
    tc_ultimo <- valores_defecto(hist, hist$especie[1], hist$mercado[1], ultimo_mes)$tc

    # Tablas de consulta, armadas una vez por sesión para que cambiar la selección
    # no recorra todo el histórico:
    #   mercados_de[[especie]]  mercados con envíos en los últimos 36 meses, por volumen
    #   historia_de(e, m)       filas de una especie-mercado
    recientes <- hist[hist$mes > ultimo_mes %m-% months(36), ]
    mercados_de <- lapply(split(recientes, recientes$especie), function(d)
      ordenar_mercados(tapply(d$kilos, d$mercado, sum)))
    por_combo <- split(hist, paste(hist$especie, hist$mercado, sep = "|"))
    historia_de <- function(e, m) por_combo[[paste(e, m, sep = "|")]]
    pronostico_de <- function(e, m) {
      f <- if (is.null(pronosticos)) NULL else pronosticos[pronosticos$especie == e & pronosticos$mercado == m, ]
      if (is.null(f)) f <- data.frame(mes = as.Date(character(0)), marginal = logical(0))
      f
    }
    p12_tab <- precios_anio_anterior(hist)
    sesgos <- sesgo_especie(obj$validacion$historial)
    mes_tc <- max(hist$mes[!is.na(hist$tc)])

    # Mercado vigente. Al cambiar la especie se fija aquí mismo el nuevo mercado,
    # sin esperar a que el navegador devuelva el selector actualizado: así el gráfico
    # salta directo a la combinación nueva, sin un paso intermedio con el mercado anterior.
    mercado_sel <- reactiveVal(NULL)

    observeEvent(input$especie, {
      m <- mercados_de[[input$especie]]
      mercado_sel(m[1])
      updateNumericInput(session, "caja", value = caja_kg(input$especie))
      updateSelectInput(session, "mercado", choices = m, selected = m[1])
    }, priority = 20)  # antes que los gráficos (prioridad 10), para que no dibujen el mercado anterior

    observeEvent(input$mercado, {
      if (nzchar(input$mercado)) mercado_sel(input$mercado)
    }, ignoreInit = TRUE)

    observeEvent(list(input$especie, mercado_sel()), {
      req(mercado_sel())
      meses <- meses_futuros
      h <- historia_de(input$especie, mercado_sel())
      req(!is.null(h))
      en_temp <- vapply(seq_along(meses), function(i)
        valores_defecto(h, input$especie, mercado_sel(), meses[i])$en_temporada, logical(1))
      f <- pronostico_de(input$especie, mercado_sel())
      marginal <- meses %in% f$mes[f$marginal]
      # Meses ya transcurridos pero sin datos publicados (Aduanas publica con ~1 mes
      # de atraso), meses fuera de temporada y de envíos marginales, marcados en la lista
      pasado <- meses < lubridate::floor_date(Sys.Date(), "month")
      marcas <- mapply(function(p, t, mg) paste(c(if (p) "ya pasó, sin datos publicados",
                                                  if (!t) "fuera de temporada",
                                                  if (t && mg) "envíos marginales"), collapse = " · "),
                       pasado, en_temp, marginal)
      etiquetas <- paste0(fmt_mes(meses), ifelse(nzchar(marcas), paste0("  (", marcas, ")"), ""))
      # Por defecto, el mismo mes que la tarjeta de la portada (el peak de la temporada)
      destacado <- if (nrow(f)) mes_destacado(f) else as.Date(NA)
      sel <- if (!is.na(destacado) && destacado %in% meses) match(destacado, meses) else
        if (any(en_temp)) which(en_temp)[1] else 1
      updateSelectInput(session, "mes", choices = setNames(as.character(meses), etiquetas),
                        selected = as.character(meses[sel]))
    })

    defectos <- reactive({
      req(mercado_sel(), input$mes)
      dv <- valores_defecto(hist, input$especie, mercado_sel(), as.Date(input$mes))
      # Sin estimación: fuera de temporada o envíos marginales (VISIBLE$frac_peak)
      f <- pronostico_de(input$especie, mercado_sel())
      dv$marginal <- dv$en_temporada && as.Date(input$mes) %in% f$mes[f$marginal]
      dv$sin_estimacion <- !dv$en_temporada || dv$marginal
      dv
    })

    # Parámetros de la consulta, con una espera corta. La espera va aquí y no sobre la
    # predicción: debounce() evalúa de inmediato lo que envuelve y solo retrasa el
    # aviso. Así, mientras se encadenan los cambios (especie -> mercado -> mes), no se
    # predicen estados intermedios. Volumen: el típico de ese mes (ver encabezado).
    parametros <- reactive({
      dv <- defectos()
      req(!is.na(dv$kilos), dv$kilos > 0)
      list(especie = input$especie, mercado = mercado_sel(), mes = as.Date(input$mes), kilos = dv$kilos)
    }) |> debounce(250)

    # Historia que ve el escenario de un mes futuro: lo observado más los meses ya
    # pronosticados antes de él, igual que en el pronóstico de temporada. Así, con el
    # volumen por defecto, el escenario coincide con la línea punteada, y para enero
    # no se salta desde el último dato real (meses atrás) sino desde diciembre estimado.
    historia_con_pronostico <- function(e, m, mes_obj) {
      h <- historia_de(e, m)
      if (is.null(pronosticos)) return(h)
      f <- pronosticos[pronosticos$especie == e & pronosticos$mercado == m & pronosticos$mes < mes_obj, ]
      if (nrow(f) == 0) return(h)
      # Mediana del modelo, sin mezcla: así la estimación encadena igual que el pronóstico
      p50 <- if (!is.null(f$p50_modelo)) f$p50_modelo else f$p50
      dplyr::bind_rows(h, data.frame(especie = e, mercado = m, mes = f$mes, fob_kg = p50,
                                     kilos = f$kilos, tc = f$tc, pronostico = TRUE))
    }

    # Una predicción por escenario; los ya vistos salen de la caché de la app. La clave
    # incluye la versión del modelo: al recargar datos nuevos no se reusan predicciones viejas.
    escenario <- reactive({
      p <- parametros()
      h <- historia_con_pronostico(p$especie, p$mercado, p$mes)
      esc <- armar_escenario(h, p$especie, p$mercado, p$mes, kilos = p$kilos, tc = tc_ultimo)
      mezclar_anio_anterior(predecir_escenario(obj, esc), p12_tab, ultimo_mes)
    }) |> bindCache(parametros(), ultimo_mes, format(obj$entrenado))

    # Serie observada y pronóstico (precalculado al iniciar la app). No depende del
    # escenario: cambiar un supuesto no toca esta parte del gráfico.
    serie <- reactive({
      req(mercado_sel())
      h <- historia_de(input$especie, mercado_sel())
      req(!is.null(h))
      h <- h[h$mes >= ultimo_mes %m-% months(48), ]
      h <- h[order(h$mes), ]
      req(nrow(h) > 0)
      f <- if (is.null(pronosticos)) NULL else
        pronosticos[pronosticos$especie == input$especie & pronosticos$mercado == mercado_sel(), ]
      if (is.null(f)) f <- data.frame(mes = as.Date(character(0)), p10 = numeric(0),
                                      p50 = numeric(0), p90 = numeric(0), marginal = logical(0))
      f <- f[!f$marginal, ]  # los meses de envíos marginales no se muestran
      list(h = completar_meses(h[, c("mes", "fob_kg", "kilos", "pct_firme")], hasta = ultimo_mes), f = f,
           color = color_especie(input$especie))  # el gráfico toma el color de la fruta
    })

    # ¿Esta especie-mercado tuvo en las pruebas un error claramente mayor al general?
    # Umbral relativo: 30% más que el error general del mes actual y siguiente.
    error_alto <- function(e, m) {
      err <- error_tipico(obj$validacion, e, m)
      !is.na(err) && err >= 1.3 * obj$validacion$por_plazo$modelo[2]
    }

    output$aviso <- renderUI({
      dv <- defectos()
      if (!dv$en_temporada) {
        return(div(class = "aviso",
            "Este mes no es parte de la temporada de", tags$b(tolower(input$especie)),
            "a", tags$b(mercado_sel()), "(en la historia hay a lo más envíos marginales): sin estimación.",
            "Elige otro mes de la lista."))
      }
      if (dv$marginal) {
        return(div(class = "aviso",
            "Envíos marginales: en este mes se envía típicamente menos del", paste0(VISIBLE$frac_peak * 100, "%"),
            "del volumen del mes peak de", tags$b(tolower(input$especie)), "a", tags$b(mercado_sel()),
            "y sus precios son atípicos: sin estimación. Elige otro mes de la lista."))
      }
      # Avisos de confiabilidad, según la validación realista (pestaña Modelo)
      avisos <- list()
      if (especie_ajustada(input$especie)) {
        avisos <- c(avisos, list(tags$span(tags$b(paste0(input$especie, ":")), texto_ajuste_corto(input$especie))))
      }
      sg <- if (!is.null(sesgos)) sesgos[sesgos$especie == input$especie & !is.na(sesgos$lado), ]
      if (!is.null(sg) && nrow(sg) == 1) {
        frac <- if (sg$lado == "bajo") sg$frac_bajo else 1 - sg$frac_bajo
        avisos <- c(avisos, list(tags$span(
          "En las pruebas el valor central quedó", tags$b(paste(sg$lado, "el valor final")),
          paste0(round(frac * 10), " de cada 10 veces (mediana ", fmt_num(abs(sg$mediana) * 100, 0), "%)."))))
      }
      err <- error_tipico(obj$validacion, input$especie, mercado_sel())
      if (error_alto(input$especie, mercado_sel())) avisos <- c(avisos, list(tags$span(
        tags$b(paste0("Mercado más incierto:")),
        paste0("error típico de ±", fmt_num(err, 0), "% en este mercado (promedio ±", fmt_num(obj$validacion$por_plazo$modelo[2], 0), "%)."))))
      hoy <- lubridate::floor_date(Sys.Date(), "month")
      if (nzchar(input$mes) && as.Date(input$mes) > hoy %m+% months(1)) avisos <- c(avisos, list(tags$span(
        "A más de un mes de hoy, úsala como referencia: rinde parecido al precio del año anterior.")))
      if (length(avisos)) div(class = "aviso aviso-info", lapply(avisos, function(a) div(a)))
    })

    # Referencia por variedad: valor central de la especie × premio típico de cada variedad
    # (premio_variedad()), para las variedades con envíos al mercado en los últimos 36 meses,
    # por volumen y con «Otras variedades» al final. NULL si no corresponde mostrarla.
    referencia_variedades <- reactive({
      if (is.null(var) || defectos()$sin_estimacion) return(NULL)
      p <- escenario()
      if (p$especie %in% SIN_VARIEDAD) return(NULL)
      ult <- max(var$mes)
      v <- var[var$especie == p$especie & var$mercado == p$mercado & var$mes > ult %m-% months(36), ]
      if (nrow(v) == 0) return(NULL)
      k <- sort(tapply(v$kilos, v$variedad, sum), decreasing = TRUE)
      orden <- c(setdiff(names(k), OTRAS_VARIEDADES), intersect(OTRAS_VARIEDADES, names(k)))
      pr <- premio_variedad(var, p$especie, p$mercado, p$mes)
      pr <- pr[pr$variedad %in% orden, ]
      if (nrow(pr) == 0) return(NULL)
      pr <- pr[order(match(pr$variedad, orden)), ]
      pr$precio <- p$p50 * pr$premio
      pr
    })

    output$variedades <- renderUI({
      r <- referencia_variedades()
      if (is.null(r)) return(NULL)
      p <- escenario()
      filas <- lapply(seq_len(nrow(r)), function(i) {
        d <- round((r$premio[i] - 1) * 100)
        tags$tr(tags$td(r$variedad[i]),
                tags$td(class = "num", paste0(if (d > 0) "+" else if (d < 0) "−" else "", abs(d), "%"),
                        if (r$fuente[i] == "todos los mercados") tags$span(class = "marca-nota", title = "Premio de todos los mercados", "*")),
                tags$td(class = "num precio", paste0("US$ ", fmt_num(r$precio[i]), "/kg")))
      })
      div(class = "panel-grafico",
          tags$h4("Referencia por variedad"),
          div(class = "tabla-desplazable", tags$table(class = "table table-sm tabla-variedades",
                     tags$thead(tags$tr(tags$th("Variedad"), tags$th(class = "num", "Premio"),
                                        tags$th(class = "num", "Precio de referencia"))),
                     tags$tbody(filas))),
          tags$p(class = "nota",
                 paste0("Referencia, no una estimación validada por variedad: el valor central de ", tolower(p$especie),
                        " (US$ ", fmt_num(p$p50), "/kg) por cuánto más o menos se pagó cada variedad frente a toda la ",
                        tolower(p$especie), " en ", MESES_NOMBRE[lubridate::month(p$mes)], " de los 3 años anteriores (valor final de ODEPA, ",
                        "meses con al menos 20 t). Premio frente a toda la especie; con *, de todos los mercados, porque la variedad no tiene esa historia en este. ",
                        "El rango probable es el de la especie."),
                 if (identical(p$especie, "Uva de mesa"))
                   "«Otras variedades» incluye las variedades nuevas, que el código arancelario no distingue."))
    })

    # Avance de la temporada: toneladas de la especie en la temporada en curso, por mercado,
    # frente a la misma fecha de la anterior. Contexto, no una señal de precio (R/temporada.R).
    output$avance <- renderUI({
      req(input$especie)
      e <- input$especie
      a <- avance_temporada(hist, e, mercado_sel(), ultimo_mes)
      titulo <- tags$h4(paste("Avance de la temporada", nombre_temporada(inicio_temporada(e, ultimo_mes))))
      if (is.null(a) || sum(a$tabla$actual) == 0)
        return(div(class = "panel-grafico", titulo,
                   tags$p(class = "nota", paste0("La temporada de ", tolower(e), " todavía no registra envíos (datos hasta ",
                                                 fmt_mes(ultimo_mes), ")."))))
      t <- a$tabla
      ton <- function(k) fmt_num(k / 1000, 0)
      var_txt <- function(v) if (is.na(v)) "—" else paste0(if (round(v * 100) > 0) "+" else if (round(v * 100) < 0) "−" else "", abs(round(v * 100)), "%")
      tot <- t[t$mercado == "Total", ]
      periodo <- if (a$desde == a$hasta) fmt_mes(a$hasta) else
        paste0(if (lubridate::year(a$desde) == lubridate::year(a$hasta)) sub(" .*", "", fmt_mes(a$desde)) else fmt_mes(a$desde), "–", fmt_mes(a$hasta))
      resumen <- paste0("De ", tolower(e), " se llevan exportadas ", ton(tot$actual), " t (", periodo, ")",
                        if (is.na(tot$variacion)) "." else paste0(", ", var_txt(tot$variacion), " frente a la misma fecha de la temporada anterior."),
                        if (!is.na(a$avance_anterior)) paste0(" A esta altura, la temporada anterior llevaba el ",
                                                             fmt_num(a$avance_anterior * 100, 0), "% de su total."))
      filas <- lapply(seq_len(nrow(t)), function(i)
        tags$tr(class = if (t$mercado[i] == "Total") "fila-total" else if (identical(t$mercado[i], mercado_sel())) "fila-sel",
                tags$td(t$mercado[i]), tags$td(class = "num", ton(t$actual[i])),
                tags$td(class = "num", ton(t$anterior[i])), tags$td(class = "num", var_txt(t$variacion[i]))))
      div(class = "panel-grafico",
          titulo,
          tags$p(class = "historial-resumen", resumen,
                 if (!is.na(a$avance_anterior) && a$avance_anterior < 0.1) tags$b(" La temporada recién empieza: la comparación cambia mucho de un mes a otro.")),
          div(class = "tabla-desplazable", tags$table(class = "table table-sm tabla-avance",
              tags$thead(tags$tr(tags$th("Mercado"), tags$th(class = "num", paste0(a$temporada, " (t)")),
                                 tags$th(class = "num", paste0(nombre_temporada(a$desde %m-% months(12)), " a la misma fecha (t)")), tags$th(class = "num", "Variación"))),
              tags$tbody(filas))),
          tags$p(class = "nota",
                 "Contexto, no una señal de precio: en estos datos, exportar más o menos que la temporada anterior casi no anticipó el precio.",
                 if (length(a$odepa)) paste0("Los datos de ", paste(fmt_mes(a$odepa), collapse = " y "), " son de ODEPA (provisorios hasta que Aduanas los publique)."),
                 paste0("Variación «—»: menos de ", AVANCE_MIN_T, " t a la misma fecha anterior.")))
    })

    output$retorno <- renderUI({
      p <- tryCatch(if (!defectos()$sin_estimacion) escenario(), error = function(e) NULL)
      propio <- !is.null(input$ret_fob) && !is.na(input$ret_fob) && input$ret_fob > 0
      fob <- if (propio) input$ret_fob else if (!is.null(p)) p$p50 else NA
      kg <- input$caja
      pct <- function(x) if (is.null(x) || is.na(x)) NA else x / 100
      r <- retorno_productor(fob, if (caja_valida(kg)) kg else NA, pct(input$ret_comision),
                             list(input$ret_materiales, input$ret_packing, input$ret_flete, input$ret_otros),
                             pct(input$ret_exportable), tc_ultimo)
      if (is.na(fob)) return(div(class = "nota", "Escribe un FOB: este mes no tiene estimación."))
      if (!caja_valida(kg)) return(div(class = "nota", "Indica los kilos por caja en la barra lateral."))
      if (is.null(r)) return(div(class = "nota", "Ingresa la comisión o los costos de tu liquidación para ver el retorno."))
      pesos <- function(x) if (is.na(x)) NULL else paste0(" · $", fmt_num(x, 0))
      fila <- function(titulo, us, clp = NA) div(class = "retorno-fila", tags$span(titulo),
                                                 tags$b(paste0("US$ ", fmt_num(us), pesos(clp))))
      tagList(
        div(class = "retorno",
            fila(paste0("Retorno por caja de ", fmt_kg(kg), " kg"), r$caja, r$caja * r$tc),
            fila("Retorno por kilo exportado", r$kg_exportado, r$clp_kg_exportado),
            if (!is.na(r$kg_entregado)) fila("Retorno por kilo entregado al packing", r$kg_entregado, r$clp_kg_entregado)),
        tags$p(class = "nota",
               paste0("FOB usado: US$ ", fmt_num(fob), "/kg (", if (propio) "el que escribiste" else
                        paste("valor central estimado de", fmt_mes(p$mes)), "). ",
                      if (!is.na(r$tc)) paste0("Pesos con el dólar observado promedio de ", fmt_mes(mes_tc), " ($", fmt_num(r$tc, 0), "). "),
                      if (is.na(r$kg_entregado)) "Con el % exportable verás también el retorno por kilo entregado. ",
                      "El FOB de la app es un promedio de todos los calibres: el tuyo puede ser mayor o menor. ",
                      "Es una referencia para revisar tu liquidación, no la reemplaza.")))
    })

    output$tarjetas <- renderUI({
      # Todo sale del escenario estimado (no de las entradas actuales), para que los
      # textos siempre correspondan al precio que se muestra.
      req(!defectos()$sin_estimacion)
      p <- escenario()
      incierto <- rango_incierto(p$p10, p$p50, p$p90)
      h <- historia_de(p$especie, p$mercado)
      p12 <- h$fob_kg[h$mes == p$mes %m-% months(12)]
      var12 <- if (length(p12)) (p$p50 / p12 - 1) * 100 else NA
      tarjeta <- function(titulo, valor, detalle, clase = NULL, extra = NULL, icono = NULL) {
        div(class = paste(c("tarjeta", clase), collapse = " "), icono, div(class = "tarjeta-titulo", titulo),
            div(class = "tarjeta-valor", valor), extra, div(class = "tarjeta-detalle", detalle))
      }
      unidad <- function(x) tags$span(class = "unidad", x)
      # Equivalente por caja (input$caja: kilos netos por caja; se omite si no sirve)
      kg <- input$caja
      por_caja <- function(...) if (caja_valida(kg)) div(class = "tarjeta-caja", ...)
      # Barra del rango: dónde cae la mediana entre P10 y P90 (muestra la asimetría)
      pos <- if (p$p90 > p$p10) (p$p50 - p$p10) / (p$p90 - p$p10) * 100 else 50
      barra <- div(class = "rango",
                   div(class = "rango-barra", div(class = "rango-p50", style = sprintf("left: %.1f%%", pos))),
                   div(class = "rango-etiquetas", tags$span("bajo"), tags$span("valor central"), tags$span("alto")))
      variacion <- if (is.na(var12)) "sin dato" else tags$span(
        class = paste("delta", if (var12 >= 0) "sube" else "baja"),
        tags$span(class = "flecha", `aria-hidden` = "true", if (var12 >= 0) "▲" else "▼"),
        paste0(if (var12 >= 0) "+" else "−", fmt_num(abs(var12), 1), "%"))
      div(class = "fila-tarjetas",
          tarjeta(paste0("Precio FOB estimado (", if (especie_entrena_ajustado(p$especie)) "ajustado" else "declarado", ")"), tagList(unidad("US$"), fmt_num(p$p50), unidad("/kg")),
                  paste(p$especie, "·", p$mercado, "·", fmt_mes(p$mes)), clase = "tarjeta-principal",
                  extra = por_caja(paste0("US$ ", fmt_num(p$p50 * kg), " por caja de ", fmt_kg(kg), " kg")),
                  icono = icono_especie(p$especie, "icono-tarjeta")),
          if (incierto) tarjeta("Rango probable", "Muy incierto",
                  paste0("En este mes el precio alto supera en más de ", VISIBLE$ratio_max,
                         " veces al bajo: el valor central sirve solo como orientación")) else
          tarjeta("Rango probable",
                  tagList(unidad("US$"), paste(fmt_num(p$p10), "–", fmt_num(p$p90))),
                  if (error_alto(p$especie, p$mercado)) {
                    "Rango más incierto: este mercado ha tenido cambios bruscos"
                  } else if (!is.null(obj$validacion)) {
                    paste("En las pruebas,", round(obj$validacion$cobertura_calibrada / 10),
                          "de cada 10 precios finales cayeron en el rango")
                  } else "Rango probable del precio",
                  extra = tagList(por_caja(paste0("US$ ", fmt_num(p$p10 * kg), "–", fmt_num(p$p90 * kg), " por caja")), barra)),
          tarjeta("Frente al mismo mes del año anterior", variacion,
                  if (length(p12)) paste("año anterior: US$", fmt_num(p12), "/kg") else "no hubo envíos ese mes"))
    })

    output$titulo_grafico <- renderUI({
      tagList(icono_especie(input$especie),
              paste("Precio FOB", if (especie_entrena_ajustado(input$especie)) "ajustado" else "declarado", "de",
                    tolower(input$especie), "a", mercado_sel(), "(US$/kg)"))
    })

    # El gráfico se dibuja una sola vez, vacío, con cinco series de id fijo:
    #   obs observado · banda P10–P90 · pron pronóstico (mediana) · mes escenario · rango su P10–P90.
    # Los observadores de abajo le cambian datos y color vía highchartProxy.
    output$grafico <- highcharter::renderHighchart({
      fila <- function(texto) paste0('<span style="color:{point.color}">\u25CF</span> ', texto, "<br/>")
      grafico_base(titulo_y = "US$/kg", x_fecha = TRUE) |>
        highcharter::hc_add_series(id = "obs", name = "Observado", type = "line", data = list(), lineWidth = 2,
                                   marker = list(enabled = TRUE, symbol = "circle"),
                                   tooltip = list(pointFormat = fila("Observado: US$ {point.y:,.2f}/kg · {point.t}"))) |>
        highcharter::hc_add_series(id = "banda", name = "Rango probable", type = "arearange", data = list(),
                                   lineWidth = 0, marker = list(enabled = FALSE), enableMouseTracking = FALSE) |>
        highcharter::hc_add_series(id = "pron", name = "Pronóstico (valor central)", type = "line", data = list(),
                                   lineWidth = 2, dashStyle = "ShortDot",
                                   marker = list(enabled = TRUE, symbol = "circle", fillColor = "#ffffff", lineWidth = 2),
                                   tooltip = list(pointFormat = fila("Pronóstico: US$ {point.y:,.2f}/kg · {point.t}"))) |>
        highcharter::hc_add_series(id = "mes", name = "Mes seleccionado", type = "scatter", data = list(),
                                   color = COLOR_TEXTO, zIndex = 5,
                                   marker = list(symbol = "diamond", radius = 7, lineColor = "#ffffff", lineWidth = 2),
                                   tooltip = list(pointFormat = fila("Mes seleccionado: US$ {point.y:,.2f}/kg · rango probable: {point.rango}"))) |>
        highcharter::hc_add_series(id = "rango", name = "Rango del mes", type = "errorbar", data = list(),
                                   linkedTo = "mes", color = COLOR_TEXTO, stemWidth = 1.5, whiskerLength = 10,
                                   zIndex = 4, enableMouseTracking = FALSE) |>
        avisar_listo()
    })

    # Serie y pronóstico: corre al cambiar especie o mercado, y cuando el gráfico
    # aparece en el navegador.
    observe({
      req(input$grafico_listo)
      s <- serie()
      f <- s$f
      col <- s$color
      hay_f <- nrow(f) > 0
      fc <- if (hay_f) completar_meses(f) else f  # corta la banda y la mediana en meses sin pronóstico
      # El tamaño de cada punto indica el volumen del mes (observado o supuesto en el
      # pronóstico), en una misma escala: así un mes de 40 t no pesa a la vista
      # lo mismo que uno de 300.000 t.
      ref <- max(c(s$h$kilos, f$kilos), na.rm = TRUE)
      radio <- function(k) lapply(ifelse(is.na(k), 0, 2 + 6 * sqrt(k / ref)), function(r) list(radius = r))
      h <- s$h
      texto_obs <- ifelse(is.na(h$fob_kg), NA, paste0(
        fmt_num(h$kilos / 1000, 0), " t",
        ifelse(is.na(h$pct_firme), "", paste0(" · ", fmt_num(h$pct_firme * 100, 0), "% a firme"))))
      texto_f <- if (hay_f) ifelse(is.na(fc$p50), NA, paste0(
        ifelse(rango_incierto(fc$p10, fc$p50, fc$p90), "Rango muy incierto",
               paste0("Rango probable: ", fmt_num(fc$p10), "–", fmt_num(fc$p90))),
        " · ", fmt_num(fc$kilos / 1000, 0), " t supuestas")) else character(0)
      actualizar_series("grafico", session, list(
        list(id = "obs", color = col,
             data = puntos(x = ms(h$mes), y = h$fob_kg, t = texto_obs, marker = radio(h$kilos))),
        list(id = "banda", color = col, fillColor = color_alfa(col, 0.15), visible = hay_f, showInLegend = hay_f,
             data = puntos(x = ms(fc$mes), low = fc$p10, high = fc$p90)),
        list(id = "pron", color = col, visible = hay_f, showInLegend = hay_f,
             marker = list(enabled = TRUE, symbol = "circle", fillColor = "#ffffff", lineColor = col, lineWidth = 2),
             data = puntos(x = ms(fc$mes), y = fc$p50, t = texto_f, marker = radio(fc$kilos)))))
    }, priority = 10)

    # Marca del escenario (series mes y rango): corre al cambiar cualquier supuesto.
    observe({
      req(input$grafico_listo)
      e <- tryCatch(if (!defectos()$sin_estimacion) escenario(), error = function(x) NULL)
      if (is.null(e)) {
        e <- list(mes = as.Date(character(0)), p50 = numeric(0), p10 = numeric(0), p90 = numeric(0))
      }
      inc <- rango_incierto(e$p10, e$p50, e$p90)
      r <- !inc  # rango muy incierto: sin barra ni números
      actualizar_series("grafico", session, list(
        list(id = "mes", data = puntos(x = ms(e$mes), y = e$p50,
                                       rango = ifelse(inc, "muy incierto", paste0(fmt_num(e$p10), "–", fmt_num(e$p90))))),
        list(id = "rango", data = puntos(x = ms(e$mes[r]), low = e$p10[r], high = e$p90[r]))))
    }, priority = 10)

    # Lo que estimamos vs lo que pasó: estimaciones de la validación realista (mes actual y
    # siguiente) de los últimos 36 meses, con su rango calibrado con lo conocido en su fecha
    historial_combo <- reactive({
      hv <- obj$validacion$historial
      req(!is.null(hv), mercado_sel())
      x <- hv[hv$especie == input$especie & hv$mercado == mercado_sel() & hv$mes > ultimo_mes %m-% months(36), ]
      x[order(x$mes), ]
    })

    output$historial <- renderUI({
      x <- tryCatch(historial_combo(), error = function(e) NULL)
      if (is.null(x) || nrow(x) == 0) return(NULL)
      dentro <- x$fob_kg >= x$p10 & x$fob_kg <= x$p90
      error <- sum(abs(x$p50 - x$fob_kg) / x$fob_kg * x$kilos) / sum(x$kilos) * 100
      div(class = "panel-grafico",
          tags$h4("Lo que estimamos vs lo que pasó"),
          tags$p(class = "historial-resumen",
                 paste0("En los últimos 36 meses hubo ", length(dentro), if (length(dentro) == 1) " estimación" else " estimaciones",
                        " de ", tolower(input$especie), " a ", mercado_sel(), ": el valor final cayó dentro del rango en ",
                        sum(dentro), " y el valor central se equivocó en promedio ", fmt_num(error, 0), "% (ponderado por volumen)."),
                 if (length(dentro) < 4) tags$b(" Son pocas para juzgar.")),
          highcharter::highchartOutput(session$ns("historial_grafico"), height = "320px"),
          tags$p(class = "nota",
                 "Estimaciones de las pruebas, no publicadas: el modelo se reentrenó en cada fecha con solo los datos",
                 "que había entonces y estimó el mes en curso o el siguiente, como lo ve hoy un usuario. El rango se calibró",
                 "solo con resultados ya conocidos en esa fecha. Valor final: FOB ajustado con el valor final de ODEPA en cada mercado.",
                 if (!especie_entrena_ajustado(input$especie))
                   paste0("En ", tolower(input$especie), " puede diferir de la línea del gráfico de arriba, que es el FOB declarado.")))
    })

    output$historial_grafico <- highcharter::renderHighchart({
      x <- historial_combo()
      req(nrow(x) > 0)
      col <- color_especie(input$especie)
      dentro <- x$fob_kg >= x$p10 & x$fob_kg <= x$p90
      texto <- paste0("Estimado US$ ", fmt_num(x$p50), " (rango ", fmt_num(x$p10), "–", fmt_num(x$p90),
                      ") · valor final US$ ", fmt_num(x$fob_kg), if (length(dentro)) ifelse(dentro, " · dentro del rango", " · fuera del rango"))
      fila <- function(t) paste0('<span style="color:{point.color}">\u25CF</span> ', t, "<br/>")
      grafico_base(titulo_y = "US$/kg", x_fecha = TRUE) |>
        highcharter::hc_add_series(name = "Rango estimado", type = "errorbar", color = col, stemWidth = 2, whiskerLength = 10,
                                   data = puntos(x = ms(x$mes), low = x$p10, high = x$p90), enableMouseTracking = FALSE, showInLegend = TRUE) |>
        highcharter::hc_add_series(name = "Valor central estimado", type = "scatter", color = col,
                                   marker = list(symbol = "circle", radius = 5, fillColor = "#ffffff", lineColor = col, lineWidth = 2),
                                   data = puntos(x = ms(x$mes), y = x$p50, t = texto),
                                   tooltip = list(pointFormat = fila("{point.t}"))) |>
        highcharter::hc_add_series(name = "Valor final dentro del rango", type = "scatter", color = col, zIndex = 5,
                                   marker = list(symbol = "circle", radius = 5),
                                   data = puntos(x = ms(x$mes[dentro]), y = x$fob_kg[dentro], t = texto[dentro]),
                                   tooltip = list(pointFormat = fila("{point.t}"))) |>
        highcharter::hc_add_series(name = "Valor final fuera del rango", type = "scatter", color = COLOR_TEXTO, zIndex = 6,
                                   marker = list(symbol = "diamond", radius = 6, lineColor = "#ffffff", lineWidth = 1),
                                   data = puntos(x = ms(x$mes[!dentro]), y = x$fob_kg[!dentro], t = texto[!dentro]),
                                   tooltip = list(pointFormat = fila("{point.t}")))
    })

    output$detalle <- renderTable({
      req(!defectos()$sin_estimacion)
      e <- escenario()
      # El precio de referencia sale del último mes "relevante": se saltan envíos
      # marginales (menos de LIMPIEZA$frac_relevante del mayor mes del último año)
      mes_ref <- e$mes %m-% months(e$meses_desde_ultimo)
      filas <- c(
        "Último precio de referencia (US$/kg)" = paste0(
          fmt_num(e$precio_ultimo), " (", fmt_mes(mes_ref), if (mes_ref > ultimo_mes) ", pronosticado", ")"),
        "Meses desde ese precio"           = e$meses_desde_ultimo,
        "Precio del mismo mes, año anterior (US$/kg)" = fmt_num(e$precio_hace_12),
        "Volumen típico del mes (t, mediana de 3 años)" = fmt_num(e$kilos / 1000, 0),
        "Cómo se estima" = if (isTRUE(e$mezcla)) paste0(
          "promedio del modelo (US$ ", fmt_num(e$p50_modelo), ") y el precio del año anterior") else "modelo",
        "Error típico en las pruebas, esta fruta y mercado" = {
          err <- error_tipico(obj$validacion, e$especie, e$mercado)
          if (is.na(err)) "sin datos suficientes" else paste0("±", fmt_num(err, 0), "%")
        }
      )
      data.frame(Variable = names(filas), Valor = unname(filas), check.names = FALSE)
    }, striped = TRUE, width = "100%", align = "lr")
  })
}
