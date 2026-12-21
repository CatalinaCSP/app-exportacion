# Módulo: portada ------------------------------------------------------------------
# Portada de la exportadora: presentación de la marca, cifras del modelo, panorama
# de la temporada por fruta, compromisos con productores y llamados a contacto. Todo se arma una vez al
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
  firme <- pct_firme_reciente(hist)

  # Cifras que respaldan el servicio
  cifra <- function(valor, texto, detalle = NULL) {
    div(class = "cifra", div(class = "cifra-valor", valor), div(class = "cifra-texto", texto),
        if (!is.null(detalle)) div(class = "cifra-detalle", detalle))
  }
  cifras <- div(class = "fila-cifras",
    cifra(length(unique(hist$especie)), "especies de fruta fresca"),
    cifra(length(setdiff(unique(hist$mercado), "Otros")), "mercados de destino"),
    # Cifras de la validación realista (R/validacion.R): las mismas de la pestaña Modelo
    # El error se muestra junto al de la regla simple (precio del año anterior), para
    # que se vea cuánto aporta el modelo y no parezca una cifra de precisión absoluta
    if (!is.null(v)) cifra(paste0("±", fmt_num(v$error_adelante, 0), "%"), "error típico del precio de referencia",
                           paste0("suponer el precio del año anterior: ±", fmt_num(v$error_adelante_anio_anterior, 0),
                                  "% · medido en ", fmt_num(v$n, 0), " estimaciones frente al valor final")),
    if (!is.null(v)) cifra(paste(round(v$cobertura_calibrada / 10), "de 10"), "precios finales dentro del rango probable",
                           "en temporadas que el modelo no conocía"))

  # Panorama: una tarjeta por fruta, con su mercado principal
  pan <- panorama_frutas(hist, pronosticos)
  tarjetas <- lapply(seq_len(nrow(pan)), function(i) {
    r <- pan[i, ]
    h <- hist[hist$especie == r$especie & hist$mercado == r$mercado, ]
    f <- pronosticos[pronosticos$especie == r$especie & pronosticos$mercado == r$mercado, ]
    f <- f[!f$marginal, ]  # el mini-gráfico no muestra los meses de envíos marginales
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
      div(class = "fruta-mes", if (sin_f) "Próximo mes" else paste(fmt_mes(r$mes), "· mes peak · estimado")),
      div(class = "fruta-precio",
          if (sin_f) "—" else tagList(span(class = "unidad", "US$"), fmt_num(r$p50), span(class = "unidad", "/kg"))),
      delta,
      div(class = "fruta-grafico", sparkline_svg(h, f, col, r$mes)),
      # Cómo se obtiene el precio: ajustado con el valor final del Banco Central o,
      # si no hay serie y se vende en consignación, declarado y provisorio
      if (especie_entrena_ajustado(r$especie)) div(
        class = "fruta-nota fruta-nota-ajustada", title = texto_ajuste_estimacion(r$especie),
        "FOB ajustado · valor final Banco Central")
      else if (especie_ajustada(r$especie)) div(
        class = "fruta-nota", title = texto_ajuste_estimacion(r$especie),
        "Valor central declarado · rango según valor final")
      else if (en_consignacion(r$especie, firme)) div(
        class = "fruta-nota", title = texto_consignacion(r$especie, firme),
        paste0("FOB declarado provisorio · ", fmt_num(100 * firme[[r$especie]], 0), "% a firme")),
      div(class = "fruta-pie",
          if (!sin_f) span(if (r$incierto) "Rango muy incierto" else paste0("Rango ", fmt_num(r$p10), "–", fmt_num(r$p90))),
          span(class = "fruta-ver", "Ver detalle →")))
  })

  servicio <- function(icono, titulo, texto) {
    div(class = "servicio", div(class = "servicio-icono", HTML(icono)), tags$h3(titulo), tags$p(texto))
  }
  svg <- function(d) sprintf('<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">%s</svg>', d)

  div(class = "inicio",
    # Portada principal
    div(class = "hero",
      div(class = "hero-etiqueta", "Fruta fresca de Chile para el mundo"),
      tags$h1("Del huerto chileno", tags$br(), span(class = "texto-degradado", "a cada mercado del mundo")),
      tags$p(class = "hero-texto",
             "Compartimos con nuestros productores y clientes el precio FOB de referencia de cada fruta,",
             "por mercado y mes, con un rango probable para planificar la temporada. Basado en el FOB",
             "de Aduanas desde", paste0(desde, ","), "ajustado con el valor final que registra el Banco Central,",
             "y comparado con lo que se publicó después."),
      div(class = "hero-botones",
          boton_contacto("Contáctanos", "boton boton-naranja"),
          tags$a(class = "boton boton-blanco", href = "#", onclick = ir(""), "Ver precios de la temporada →")),
      cifras),

    # Panorama de la temporada
    div(class = "seccion-inicio",
      div(class = "seccion-cabecera",
          div(class = "seccion-etiqueta", "Panorama de la temporada"),
          tags$h2("Precio de referencia por fruta"),
          tags$p(class = "seccion-texto",
                 "Precio FOB de referencia para el mes peak (el de más volumen) de la temporada en curso o la siguiente, en el mercado principal de cada fruta,",
                 "con su rango probable y la comparación con el mismo mes del año anterior.",
                 "Haz clic en una fruta para ver el detalle.")),
      div(class = "grilla-frutas", tarjetas),
      tags$p(class = "nota nota-centro",
             paste0("Datos de Aduanas hasta ", fmt_mes(max(hist$mes)), ". Línea continua: precio FOB observado; ",
                    "punteada y banda: referencia y rango probable (8 de cada 10 casos). «Ajustado»: FOB corregido con el ",
                    "valor final que registra el Banco Central (los últimos meses son provisorios). «Valor central declarado»: ",
                    "el precio sigue lo declarado en Aduanas y el rango, calibrado contra el valor final, es más ancho. ",
                    "«Declarado provisorio»: fruta sin serie en el Banco Central que se vende en consignación. ",
                    "No se estiman los meses de envíos marginales (menos del ", VISIBLE$frac_peak * 100, "% del volumen del mes peak). ",
                    "Son estimaciones de referencia, no garantizan un precio y no anticipan quiebres bruscos de mercado."))),

    # Servicios
    div(class = "seccion-inicio",
      div(class = "seccion-cabecera",
          div(class = "seccion-etiqueta", "Para nuestros productores"),
          tags$h2("Información para planificar cada temporada")),
      div(class = "grilla-servicios",
        servicio(svg('<path d="M3 3v18h18"/><path d="M7 15l4-4 3 3 5-6"/>'),
                 "Referencia para conversar tu liquidación",
                 paste("Compara el FOB de tu liquidación con el FOB de Chile por especie, mercado y mes.",
                       "Lo que recibes es ese FOB menos comisión, embalaje, frío y materiales.")),
        servicio(svg('<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18M8 14h3M8 17h6"/>'),
                 "Actualización mensual",
                 "Los precios se actualizan con cada publicación de Aduanas, que llega con unos 2 meses de atraso."),
        servicio(svg('<rect x="3" y="3" width="7" height="9" rx="1.5"/><rect x="14" y="3" width="7" height="5" rx="1.5"/><rect x="14" y="12" width="7" height="9" rx="1.5"/><rect x="3" y="16" width="7" height="5" rx="1.5"/>'),
                 "Mercados y especies",
                 "Revisa la historia de precios y volúmenes de cada fruta en Estados Unidos, China, Europa y los demás destinos."))),

    # Llamado final (solo si hay a dónde llevar al visitante)
    if (hay_contacto()) div(class = "cta-final",
      tags$h2("¿Produces fruta? Exportemos juntos."),
      tags$p("Conversemos sobre tus especies, tu temporada y los mercados donde llegar."),
      boton_contacto("Contáctanos", "boton boton-naranja"))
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
