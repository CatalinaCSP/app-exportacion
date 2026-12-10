# Dólar observado (CLP por US$) -------------------------------------------------
# Fuente principal: API BDE del Banco Central de Chile (serie F073.TCO.PRE.Z.D).
#   Requiere registro gratuito en https://si3.bcentral.cl/estadisticas/Principal1/web_services/
#   y las variables BCCH_USER / BCCH_PASS en .Renviron.
# Respaldo sin credenciales: mindicador.cl (republica la misma serie del BCCh).

BCCH_URL   <- "https://si3.bcentral.cl/SieteRestWS/SieteRestWS.ashx"
BCCH_SERIE <- "F073.TCO.PRE.Z.D"

dolar_bcch <- function(desde, hasta,
                       user = Sys.getenv("BCCH_USER"), pass = Sys.getenv("BCCH_PASS")) {
  if (!nzchar(user) || !nzchar(pass)) stop("Faltan BCCH_USER y BCCH_PASS en .Renviron")
  js <- leer_json_url(BCCH_URL, query = list(
    user = user, pass = pass,
    firstdate = format(as.Date(desde)), lastdate = format(as.Date(hasta)),
    timeseries = BCCH_SERIE, `function` = "GetSeries"))
  if (!identical(as.integer(js$Codigo), 0L)) stop("API Banco Central: ", js$Descripcion)
  obs <- js$Series$Obs
  data.frame(fecha = as.Date(obs$indexDateString, format = "%d-%m-%Y"),
             tc    = suppressWarnings(as.numeric(obs$value))) |>
    dplyr::filter(!is.na(tc))
}

dolar_mindicador <- function(desde, hasta) {
  anios <- seq(as.integer(format(as.Date(desde), "%Y")), as.integer(format(as.Date(hasta), "%Y")))
  dplyr::bind_rows(lapply(anios, function(a) {
    js <- con_reintentos(function() leer_json_url(paste0("https://mindicador.cl/api/dolar/", a)))
    if (length(js$serie) == 0) return(NULL)
    data.frame(fecha = as.Date(substr(js$serie$fecha, 1, 10)), tc = js$serie$valor)
  })) |>
    dplyr::filter(fecha >= as.Date(desde), fecha <= as.Date(hasta))
}

# Serie diaria desde la API del Banco Central o, si no hay credenciales, mindicador.cl
descargar_dolar_diario <- function(desde, hasta) {
  tryCatch({
    d <- dolar_bcch(desde, hasta)
    message("Tipo de cambio: API Banco Central (", nrow(d), " días)")
    d$fuente <- "Banco Central"
    d
  }, error = function(e) {
    message("Tipo de cambio: no se usó la API del Banco Central (", conditionMessage(e),
            "). Uso mindicador.cl como respaldo.")
    d <- dolar_mindicador(desde, hasta)
    message("Tipo de cambio: mindicador.cl (", nrow(d), " días desde ", format(as.Date(desde)), ")")
    d$fuente <- "mindicador.cl"
    d
  })
}

ruta_tc_diario <- function() file.path(RUTAS$raw_bcch, "dolar_observado_diario.csv")

leer_tc_diario <- function() {
  if (!file.exists(ruta_tc_diario())) return(NULL)
  d <- utils::read.csv(ruta_tc_diario(), stringsAsFactors = FALSE)
  d$fecha <- as.Date(d$fecha)
  d
}

# Descarga incremental: solo pide desde el año del último dato guardado y lo une
# con lo que ya había. Si la fuente no responde, conserva los datos guardados
# (avisando hasta qué fecha llegan) en vez de detener la actualización.
# completo = TRUE vuelve a bajar toda la serie desde `desde`.
descargar_tipo_cambio <- function(desde = "2014-01-01", hasta = Sys.Date(), completo = FALSE) {
  previo <- leer_tc_diario()
  hay_previo <- !is.null(previo) && nrow(previo) > 0
  inicio <- if (!completo && hay_previo) {
    max(as.Date(desde), lubridate::floor_date(max(previo$fecha), "year"))
  } else as.Date(desde)

  nuevo <- tryCatch(descargar_dolar_diario(inicio, hasta), error = function(e) {
    if (!hay_previo) {
      stop("No se pudo descargar el dólar observado y no hay datos guardados: ",
           conditionMessage(e), call. = FALSE)
    }
    message("Tipo de cambio: no se pudo descargar (", conditionMessage(e), ").\n",
            "  Se mantienen los datos guardados, que llegan hasta el ",
            format(max(previo$fecha), "%d-%m-%Y"), ". Vuelve a intentarlo más tarde.")
    NULL
  })

  # Los datos recién descargados reemplazan a los guardados en las mismas fechas
  diario <- dplyr::bind_rows(nuevo, previo) |>
    dplyr::distinct(fecha, .keep_all = TRUE) |>
    dplyr::arrange(fecha)
  dir.create(RUTAS$raw_bcch, showWarnings = FALSE, recursive = TRUE)
  utils::write.csv(diario, ruta_tc_diario(), row.names = FALSE)

  mensual <- diario |>
    dplyr::mutate(mes = lubridate::floor_date(fecha, "month")) |>
    dplyr::group_by(mes) |>
    dplyr::summarise(tc = mean(tc), fuente_tc = dplyr::first(fuente), .groups = "drop")
  utils::write.csv(mensual, RUTAS$tipo_cambio, row.names = FALSE)
  invisible(mensual)
}

leer_tipo_cambio <- function() {
  if (!file.exists(RUTAS$tipo_cambio)) return(NULL)
  d <- utils::read.csv(RUTAS$tipo_cambio, stringsAsFactors = FALSE)
  d$mes <- as.Date(d$mes)
  d
}
