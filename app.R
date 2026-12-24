# Dashboard: estimación del precio FOB de exportación de fruta fresca chilena
# Ejecutar con shiny::runApp() desde la raíz del proyecto.
# Shiny carga automáticamente R/*.R; los módulos se cargan abajo.

library(shiny)
library(lubridate)

# local = environment(): los módulos deben ver las funciones de R/, que Shiny
# carga en el entorno padre de app.R (no en el global)
for (f in list.files("modules", pattern = "\\.R$", full.names = TRUE)) {
  source(f, encoding = "UTF-8", local = environment())
}

# Datos, modelo y pronósticos compartidos por todas las sesiones. Se vuelven a leer
# solos cuando scripts/actualizar_todo.R deja archivos nuevos (cambia su fecha de
# modificación): la app en línea toma el mes nuevo sin reiniciarla. Si la lectura
# falla (p. ej. el archivo se está escribiendo justo ahora), se sigue con lo anterior.
estado_app <- new.env()

fechas_archivos <- function() {
  paste(file.mtime(c(RUTAS$dataset, RUTAS$modelo, RUTAS$pronosticos, ruta_eurostat())), collapse = "|")
}

cargar_estado <- function() {
  if (!file.exists(RUTAS$dataset) || !file.exists(RUTAS$modelo)) return(estado_app$actual)
  if (!is.null(estado_app$actual) && identical(estado_app$fechas, fechas_archivos())) {
    return(estado_app$actual)
  }
  nuevo <- tryCatch({
    hist <- readRDS(RUTAS$dataset)
    obj  <- readRDS(RUTAS$modelo)
    # Pronósticos de temporada de todas las especie-mercado: se leen de
    # models/pronosticos.rds (o se calculan una vez si faltan) y los comparten
    # todas las sesiones, así cambiar la selección no recalcula nada.
    pronosticos <- cargar_pronosticos(obj, hist, horizonte = 15)
    precalentar(hist, obj)
    # Importaciones de la UE por origen (competencia, solo para el Histórico; puede faltar)
    imp <- tryCatch(leer_importaciones_ue(), error = function(e) NULL)
    list(hist = hist, obj = obj, pronosticos = pronosticos, imp = imp)
  }, error = function(e) {
    message("No se pudieron cargar los datos: ", conditionMessage(e))
    NULL
  })
  if (is.null(nuevo)) return(estado_app$actual)
  if (!is.null(estado_app$actual)) message("Datos actualizados: hasta ", fmt_mes(max(nuevo$hist$mes)))
  estado_app$actual <- nuevo
  estado_app$fechas <- fechas_archivos()  # después de cargar: cargar_pronosticos puede reescribirlos
  nuevo
}

tema <- bslib::bs_theme(
  version = 5, primary = COLOR_ACENTO, success = "#006c10", danger = "#c62f30",
  bg = "#ffffff", fg = COLOR_TEXTO, "body-bg" = COLOR_FONDO,
  # Inter (la tipografía de la marca) si hay internet; si no, la del sistema
  base_font = bslib::font_collection("Inter", "system-ui", "-apple-system", "Segoe UI", "sans-serif"),
  "border-radius" = "0.5rem", "border-radius-lg" = "0.875rem", "border-color" = "#e8e2d3",
  "input-border-color" = "#d9d2bf", "headings-font-weight" = 700,
  "navbar-padding-y" = "0.6rem")

# Marca de la barra superior: logo + nombre de la empresa + producto
marca <- tags$span(
  class = "marca", logo_marca(32),
  tags$span(class = "marca-texto", tags$span(class = "marca-nombre", MARCA$nombre),
            tags$small(MARCA$producto)))

# Precalentamiento: lo que es lento solo la primera vez en cada proceso de R se hace
# al arrancar (o al recargar datos), para que no lo pague el primer usuario.
#   - compilar el tema (Sass), ~2 s
#   - primer gráfico highcharter (carga del paquete y del widget)
#   - primera predicción del modelo, ~2 s (prepara el bosque)
invisible(bslib::bs_theme_dependencies(tema))
precalentar <- function(hist, obj) {
  invisible(htmltools::renderTags(highcharter::hc_add_series(grafico_base(), data = c(1, 2))))
  invisible(predecir_escenario(obj, armar_escenario(hist, hist$especie[1], hist$mercado[1],
                                                    max(hist$mes) %m+% months(1), kilos = 1e6,
                                                    tc = stats::median(hist$tc, na.rm = TRUE))))
}

# Hoja de estilos con la fecha de modificación en la URL: al cambiar el CSS, el
# navegador descarga la versión nueva en vez de usar la que tenía guardada.
hoja_estilos <- tags$link(rel = "stylesheet", href = paste0(
  "css/estilos.css?v=", format(file.mtime("www/css/estilos.css"), "%Y%m%d%H%M%S")))

pie <- function(hist, obj) {
  tags$footer(class = "pie",
    div(class = "pie-marca", logo_marca(20),
        tags$span(tags$b(MARCA$nombre), " · Exportadora de fruta fresca"),
        if (!is.na(MARCA$sitio)) tags$a(href = MARCA$sitio, target = "_blank", rel = "noopener", "· Visita nuestro sitio"),
        if (isTRUE(MARCA$demostracion)) tags$span(class = "pie-demo", paste0("· ", MARCA$nombre, " es una marca de demostración")),
        tags$span(class = "pie-credito", "Hecho por", logo_inference(18), tags$b("Inference"))),
    div(paste0(
      "Fuentes: Servicio Nacional de Aduanas (datos.gob.cl); ODEPA (meses que Aduanas aún no publica); Banco Central de Chile (exportaciones de la Balanza de pagos y dólar observado); Eurostat (importaciones de la UE). ",
      texto_datos_hasta(hist), ". Modelo entrenado el ",
      format(obj$entrenado, "%d-%m-%Y"), ".")))
}

pagina_sin_datos <- fluidPage(
  theme = tema,
  tags$head(hoja_estilos),
  div(class = "panel-grafico", style = "max-width: 760px; margin: 40px auto;",
      tags$h3("Faltan los datos o el modelo"),
      tags$p("Ejecuta desde la raíz del proyecto (la primera vez tarda unos minutos):"),
      tags$pre("Rscript scripts/00_instalar_paquetes.R\nRscript scripts/actualizar_todo.R"),
      tags$p("y luego vuelve a iniciar la app."))
)

# Aviso si el último mes con datos es muy antiguo: Aduanas publica con ~2 meses de
# atraso, así que más de 4 indica que la actualización mensual no está corriendo.
aviso_desactualizado <- function(hist) {
  ultimo <- max(hist$mes)
  if (ultimo >= lubridate::floor_date(Sys.Date(), "month") %m-% months(4)) return(NULL)
  div(class = "aviso aviso-desactualizado",
      tags$b("Datos desactualizados: "),
      paste0("el último mes publicado que usa el dashboard es ", fmt_mes(ultimo),
             ". Las estimaciones se basan en información antigua."))
}

construir_ui <- function(e) {
  hist <- e$hist; obj <- e$obj; pronosticos <- e$pronosticos
  navbarPage(
  id = "pagina",
  title = marca,
  windowTitle = paste(MARCA$nombre, "·", MARCA$producto),
  theme = tema,
  collapsible = TRUE,
  header = tagList(
    tags$head(
      tags$link(rel = "preconnect", href = "https://fonts.googleapis.com"),
      tags$link(rel = "stylesheet", href = "https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap"),
      hoja_estilos),
    aviso_desactualizado(hist)),
  footer = pie(hist, obj),
  tabPanel("Inicio", mod_inicio_ui("inicio", hist, obj, pronosticos)),
  tabPanel("Estimación", mod_prediccion_ui("pred", hist, obj)),
  tabPanel("Histórico", mod_historico_ui("hist", hist)),
  tabPanel("Modelo", mod_modelo_ui("modelo")),
  tabPanel("Acerca de",
    div(class = "panel-grafico", style = "max-width: 900px;",
      tags$h4("Qué estima este dashboard"),
      tags$p("El precio FOB promedio (US$ por kilo neto) de cada especie de fruta fresca exportada desde",
             "Chile, por mercado de destino y mes. Parte del valor FOB total dividido por los kilos netos",
             "declarados en los Documentos Únicos de Salida (DUS) de Aduanas, al momento del embarque."),
      tags$p("En cereza, uva de mesa, arándano, manzana, pera, kiwi, ciruela y palta se calcula además el",
             tags$b("valor final:"), "el FOB de cada mes multiplicado por el cociente entre el valor exportado que",
             "registra el Banco Central en la Balanza de pagos (que reemplaza lo declarado por el valor definitivo",
             "de los Informes de Variación de Valor) y el FOB declarado en los DUS. Durazno y nectarín, mandarina",
             "y limón no tienen serie en el Banco Central y quedan con el FOB declarado."),
      tags$p("Cómo se usa el valor final: en kiwi, manzana, pera y palta la estimación aprende de él. En cereza, uva,",
             "ciruela y arándano aprende de lo declarado, porque su diferencia con el valor final cambia mucho de un",
             "año a otro y, en pruebas desde 2019, así se equivocaba menos; pero su rango probable se calibra",
             "contra el valor final, y por eso es más ancho. En todas, el error y el rango se miden contra el valor final."),
      tags$p(tags$b("Mercados:"), "los países que reciben al menos 5% del volumen de su región van por separado",
             "(Países Bajos, Reino Unido, España, Alemania e Italia; India, Taiwán, Corea del Sur y Japón; Brasil,",
             "Colombia, Ecuador, México y Argentina). El resto de cada región se agrupa en «Europa (otros)», «Asia",
             "(otros)» y «Latinoamérica (otros)». Hong Kong va con China: recibe menos de 1% de lo que va a China,",
             "a un precio parecido."),
      tags$h4("Fuentes"),
      tags$ul(
        tags$li(tags$b("Aduanas (datos.gob.cl):"), "registros de exportación con FOB y kilos por código",
                "arancelario y país. Es la base del modelo."),
        tags$li(tags$b("ODEPA (Boletín de fruta):"), "rellena los meses que Aduanas aún no publica en datos.gob.cl",
                "(sale unos días antes, con los mismos kilos y FOB). Cuando llega Aduanas, se usa Aduanas."),
        tags$li(tags$b("Banco Central de Chile:"), "exportaciones de fruta por producto de la Balanza de pagos",
                "(valor final, para el ajuste) y dólar observado (API BDE; respaldo del dólar: mindicador.cl)."),
        tags$li(tags$b("Eurostat (Comext):"), "importaciones mensuales de la Unión Europea por país de origen,",
                "para ver la competencia de Chile en Europa (pestaña Histórico). Valor de aduana en euros; no incluye",
                "al Reino Unido. El modelo no la usa.")),
      tags$h4("Cuidado al interpretar"),
      tags$ul(
        tags$li(tags$b("El FOB declarado no es el precio liquidado; por eso se ajusta."),
                "Casi toda la cereza, el arándano, la uva, la ciruela, el durazno, la palta y los cítricos se exportan",
                "en consignación: el FOB que se declara al embarcar es una estimación del exportador, y el valor final",
                "llega meses después con el Informe de Variación de Valor (IVV). Entre 2015 y 2026, el valor final",
                "difirió de lo declarado en promedio ±30% por temporada en cereza, ±18–20% en uva, ciruela y palta,",
                "±7% en arándano y ±5–9% en manzana, pera y kiwi, en cualquier dirección (en la cereza 2024–25 quedó",
                "13% bajo lo declarado). La pestaña Histórico permite ver ambos precios."),
        tags$li(tags$b("Límites del ajuste."),
                "El factor es nacional: es el mismo para todos los mercados de una fruta en un mes, aunque la",
                "diferencia entre lo declarado y lo final pueda ser mayor en un mercado que en otro. Los últimos",
                "6 meses son provisorios, porque el Banco Central los revisa a medida que llegan los IVV. Durazno y",
                "nectarín, mandarina y limón quedan con el FOB declarado, que en consignación es provisorio."),
        tags$li(tags$b("El FOB no es el retorno al productor."),
                "Lo que recibe el productor es el FOB menos la comisión de la exportadora, el embalaje, el frío y los",
                "materiales. Para comparar con una liquidación, usa la línea FOB de la liquidación."),
        tags$li("Es un precio de referencia, no un pronóstico garantizado: más allá del mes siguiente el",
                "modelo solo rinde parecido a suponer el precio del año anterior, por eso desde ahí la",
                "estimación promedia ambos. No anticipa quiebres bruscos de mercado.",
                "La pestaña Modelo muestra cuánto se equivocó en pruebas frente a lo que Aduanas publicó después."),
        tags$li("Es un promedio por especie: no distingue variedad, calibre ni calidad."),
        tags$li("El rango probable (8 de cada 10 casos en las pruebas) refleja la variación histórica; no anticipa shocks nuevos",
                "(aranceles, problemas sanitarios, fletes)."))
    ))
  )
}

# ui como función: se arma en cada visita con los datos vigentes
ui <- function(req) {
  e <- cargar_estado()
  if (is.null(e)) pagina_sin_datos else construir_ui(e)
}

server <- function(input, output, session) {
  e <- cargar_estado()
  if (is.null(e)) return(invisible())
  mod_inicio_server("inicio")
  mod_prediccion_server("pred", e$hist, e$obj, e$pronosticos)
  mod_historico_server("hist", e$hist, e$imp)
  mod_modelo_server("modelo", e$obj)
}

# Primera carga al arrancar (con precalentamiento), no en la primera visita
invisible(cargar_estado())

shinyApp(ui, server)
