# Módulo: portada ------------------------------------------------------------------
# Presenta el servicio a empresas exportadoras: propuesta de valor, cifras del modelo,
# panorama de la temporada por fruta y llamados a contacto. Todo se arma una vez al
# iniciar la app (no depende de la sesión), salvo la navegación al hacer clic.

# Sin destino configurado (MARCA$contacto en R/config.R) no se muestra: un botón que no
# lleva a ninguna parte se ve peor que no tenerlo.
hay_contacto <- function() !is.na(MARCA$contacto) && nzchar(MARCA$contacto)
boton_contacto <- function(texto, clase) {
  if (!hay_contacto()) return(NULL)
  tags$a(class = clase, href = MARCA$contacto, target = "_blank", rel = "noopener", texto)
}

mod_inicio_ui <- function(id, hist, obj, pronosticos) {
  ns <- NS(id)
  ir <- function(especie = "") sprintf("Shiny.setInputValue('%s', %s, {priority: 'event'}); return false;",
                                       ns("ir"), jsonlite::toJSON(especie, auto_unbox = TRUE))
  v <- obj$validacion
  desde <- lubridate::year(min(hist$mes))

  # Cifras que respaldan el servicio
  cifra <- function(valor, texto, detalle = NULL) {
    div(class = "cifra", div(class = "cifra-valor", valor), div(class = "cifra-texto", texto),
        if (!is.null(detalle)) div(class = "cifra-detalle", detalle))
  }
  cifras <- div(class = "fila-cifras",
    cifra(length(unique(hist$especie)), "especies de fruta fresca"),
    cifra(length(setdiff(unique(hist$mercado), "Otros")), "mercados de destino"),
    # Cifras de la validación realista (R/validacion.R): las mismas de la pestaña Modelo
    if (!is.null(v)) cifra(paste0("±", fmt_num(v$error_adelante, 0), "%"), "error típico del precio de referencia",
                           paste("medido en", fmt_num(v$n, 0), "estimaciones contra lo que realmente ocurrió")),
    if (!is.null(v)) cifra(paste(round(v$cobertura_calibrada / 10), "de 10"), "precios reales dentro del rango estimado",
                           "en temporadas que el modelo no conocía"))

  # Panorama: una tarjeta por fruta, con su mercado principal
  pan <- panorama_frutas(hist, pronosticos)
  tarjetas <- lapply(seq_len(nrow(pan)), function(i) {
    r <- pan[i, ]
    h <- hist[hist$especie == r$especie & hist$mercado == r$mercado, ]
    f <- pronosticos[pronosticos$especie == r$especie & pronosticos$mercado == r$mercado, ]
    col <- color_especie(r$especie)
    sin_f <- is.na(r$p50)
    delta <- if (sin_f || is.na(r$variacion)) {
      span(class = "chip-delta neutro", if (sin_f) "fuera de temporada" else "sin dato del año anterior")
    } else if (abs(r$variacion) < 0.05) {
      span(class = "chip-delta neutro", paste("= igual que", fmt_mes(r$mes %m-% months(12))))
    } else {
      sube <- r$variacion >= 0
      span(class = paste("chip-delta", if (sube) "sube" else "baja"),
           span(`aria-hidden` = "true", if (sube) "▲" else "▼"),
           paste0(if (sube) "+" else "−", fmt_num(abs(r$variacion), 1), "% vs ",
                  fmt_mes(r$mes %m-% months(12))))
    }
    tags$a(
      class = "fruta", href = "#", onclick = ir(r$especie), style = sprintf("--fruta: %s;", col),
      title = paste("Ver la estimación de", tolower(r$especie), "a", r$mercado),
      div(class = "fruta-cabecera",
          icono_especie(r$especie, "fruta-icono"),
          div(div(class = "fruta-nombre", r$especie), div(class = "fruta-mercado", paste("→", r$mercado)))),
      div(class = "fruta-mes", if (sin_f) "Próximo mes" else paste(fmt_mes(r$mes), "· estimado")),
      div(class = "fruta-precio",
          if (sin_f) "—" else tagList(span(class = "unidad", "US$"), fmt_num(r$p50), span(class = "unidad", "/kg"))),
      delta,
      div(class = "fruta-grafico", sparkline_svg(h, f, col, r$mes)),
      div(class = "fruta-pie",
          if (!sin_f) span(paste0("Rango ", fmt_num(r$p10), "–", fmt_num(r$p90))),
          span(class = "fruta-ver", "Ver detalle →")))
  })

  servicio <- function(icono, titulo, texto) {
    div(class = "servicio", div(class = "servicio-icono", HTML(icono)), tags$h3(titulo), tags$p(texto))
  }
  svg <- function(d) sprintf('<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">%s</svg>', d)

  div(class = "inicio",
    # Portada principal
    div(class = "hero",
      div(class = "hero-etiqueta", "Inteligencia de mercado · Fruta fresca · Chile"),
      tags$h1("El precio de referencia", tags$br(), span(class = "texto-degradado", "de tu fruta en cada mercado")),
      tags$p(class = "hero-texto",
             "Precio FOB de referencia por especie, mercado y mes, con un rango probable para presupuestar,",
             "y la historia de cada temporada. Basado en datos de Aduanas desde ", paste0(desde, ","),
             "y validado contra lo que realmente ocurrió."),
      div(class = "hero-botones",
          boton_contacto("Agenda una conversación", "boton boton-blanco"),
          tags$a(class = "boton boton-contorno", href = "#", onclick = ir(""), "Probar el estimador →")),
      cifras),

    # Panorama de la temporada
    div(class = "seccion-inicio",
      div(class = "seccion-cabecera",
          div(class = "seccion-etiqueta", "Panorama de la temporada"),
          tags$h2("Precio de referencia por fruta"),
          tags$p(class = "seccion-texto",
                 "Precio FOB de referencia para el próximo mes en temporada, en el mercado principal de cada fruta,",
                 "con su rango probable y la comparación con el mismo mes del año anterior.",
                 "Haz clic en una fruta para ver el detalle.")),
      div(class = "grilla-frutas", tarjetas),
      tags$p(class = "nota nota-centro",
             paste0("Datos de Aduanas hasta ", fmt_mes(max(hist$mes)), ". Línea continua: precio observado; ",
                    "punteada y banda: referencia y rango P10–P90. Son estimaciones de referencia, no garantizan un precio ",
                    "y no anticipan quiebres bruscos de mercado."))),

    # Servicios
    div(class = "seccion-inicio",
      div(class = "seccion-cabecera",
          div(class = "seccion-etiqueta", "Para empresas exportadoras"),
          tags$h2("Lo llevamos a los datos de tu empresa")),
      div(class = "grilla-servicios",
        servicio(svg('<path d="M3 3v18h18"/><path d="M7 15l4-4 3 3 5-6"/>'),
                 "Tus precios frente al mercado",
                 "Comparamos tus liquidaciones por especie, variedad y mercado con el precio de referencia, para ver dónde estás sobre o bajo el promedio."),
        servicio(svg('<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18M8 14h3M8 17h6"/>'),
                 "Reportes automáticos",
                 "Informes de temporada que se actualizan solos con cada publicación de Aduanas y llegan a tu equipo."),
        servicio(svg('<rect x="3" y="3" width="7" height="9" rx="1.5"/><rect x="14" y="3" width="7" height="5" rx="1.5"/><rect x="14" y="12" width="7" height="9" rx="1.5"/><rect x="3" y="16" width="7" height="5" rx="1.5"/>'),
                 "Dashboards a medida",
                 "Tableros como este para tu área comercial, conectados a tus datos y con los indicadores que usas para decidir."))),

    # Llamado final (solo si hay a dónde llevar al visitante)
    if (hay_contacto()) div(class = "cta-final",
      tags$h2("¿Exportas fruta? Conversemos."),
      tags$p("Te mostramos cómo se vería este análisis con tus especies, mercados y datos."),
      boton_contacto("Agenda una conversación", "boton boton-blanco"))
  )
}

mod_inicio_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    # Clic en una fruta (o en "Probar el estimador"): ir a Estimación con esa fruta.
    # El mercado lo elige la pestaña Estimación (el de más volumen), el mismo de la tarjeta.
    observeEvent(input$ir, {
      raiz <- session$rootScope()
      if (nzchar(input$ir)) updateSelectizeInput(raiz, "pred-especie", selected = input$ir)
      updateNavbarPage(raiz, "pagina", selected = "Estimación")
    })
  })
}
