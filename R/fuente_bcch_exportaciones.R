# Banco Central: exportaciones de fruta por producto (Balanza de pagos) ------------
# Valor mensual exportado (US$ millones) de 8 especies, serie
# F068.B1.FLU.<código>.0.C.N.Z.Z.Z.Z.6.0.M (código en ESPECIES$serie_bcch).
#
# Por qué: en fruta, el FOB de los DUS es el que estima el exportador al embarcar.
# Casi todo se vende en consignación, y el valor final llega meses después con el
# Informe de Variación de Valor (IVV). El Banco Central reemplaza el valor estimado
# por el definitivo a medida que llegan los IVV, y los reasigna al mes del embarque
# original (BdP, Fuentes y métodos, 3.2). El cociente valor BCCh / FOB DUS de cada
# especie-mes es el "factor de ajuste" que se aplica al precio (R/dataset.R).
#
# Los meses pasados se revisan cada vez que llegan IVV: por eso se baja siempre la
# serie completa. Para no reentrenar por revisiones mínimas, el archivo guardado solo
# se reemplaza si algún mes relevante cambió más que AJUSTE_BCCH$tolerancia_revision.

BCCH_SERIE_EXPORT <- "F068.B1.FLU.%s.0.C.N.Z.Z.Z.Z.6.0.M"

ruta_bcch_export <- function() file.path(RUTAS$raw_bcch, "exportaciones_fruta.csv")

exportaciones_bcch_api <- function(desde = "2015-01-01", hasta = Sys.Date(),
                                   user = Sys.getenv("BCCH_USER"), pass = Sys.getenv("BCCH_PASS")) {
  if (!nzchar(user) || !nzchar(pass)) stop("Faltan BCCH_USER y BCCH_PASS en .Renviron")
  esp <- ESPECIES[!is.na(ESPECIES$serie_bcch), ]
  dplyr::bind_rows(lapply(seq_len(nrow(esp)), function(i) {
    js <- con_reintentos(function() leer_json_url(BCCH_URL, query = list(
      user = user, pass = pass, firstdate = format(as.Date(desde)), lastdate = format(as.Date(hasta)),
      timeseries = sprintf(BCCH_SERIE_EXPORT, esp$serie_bcch[i]), `function` = "GetSeries")))
    if (!identical(as.integer(js$Codigo), 0L)) stop("API Banco Central: ", js$Descripcion)
    obs <- js$Series$Obs
    data.frame(especie = esp$especie[i],
               mes = as.Date(obs$indexDateString, format = "%d-%m-%Y"),
               valor_musd = suppressWarnings(as.numeric(obs$value)))
  })) |>
    dplyr::filter(!is.na(valor_musd))
}

leer_exportaciones_bcch <- function() {
  if (!file.exists(ruta_bcch_export())) return(NULL)
  d <- utils::read.csv(ruta_bcch_export(), stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  d$mes <- as.Date(d$mes)
  d
}

# ¿Cambió la serie lo suficiente para reemplazar la guardada? Hay cambio si aparecen
# meses nuevos o si algún mes con al menos `valor_min` US$ millones varió más que
# `tolerancia` (relativo).
revision_relevante <- function(previo, nuevo, tolerancia = AJUSTE_BCCH$tolerancia_revision,
                               valor_min = AJUSTE_BCCH$valor_min_musd) {
  if (is.null(previo) || nrow(previo) == 0) return(TRUE)
  x <- dplyr::full_join(previo, nuevo, by = c("especie", "mes"), suffix = c("_antes", "_nuevo"))
  if (anyNA(x$valor_musd_antes) || anyNA(x$valor_musd_nuevo)) return(TRUE)
  grandes <- pmax(x$valor_musd_antes, x$valor_musd_nuevo) >= valor_min
  any(abs(x$valor_musd_nuevo[grandes] / x$valor_musd_antes[grandes] - 1) > tolerancia)
}

# Descarga y guarda. Si la API falla, conserva lo guardado y sigue (avisando).
# Devuelve invisible TRUE si el archivo guardado cambió.
descargar_exportaciones_bcch <- function() {
  previo <- leer_exportaciones_bcch()
  nuevo <- tryCatch(exportaciones_bcch_api(), error = function(e) {
    if (is.null(previo)) {
      stop("No se pudieron descargar las exportaciones de fruta del Banco Central y no hay datos guardados: ",
           conditionMessage(e), call. = FALSE)
    }
    message("Exportaciones Banco Central: no se pudo descargar (", conditionMessage(e), ").\n",
            "  Se mantienen los datos guardados, hasta ", format(max(previo$mes), "%Y-%m"), ".")
    NULL
  })
  if (is.null(nuevo)) return(invisible(FALSE))
  if (!revision_relevante(previo, nuevo)) {
    message("Exportaciones Banco Central: sin revisiones relevantes (datos hasta ",
            format(max(nuevo$mes), "%Y-%m"), ").")
    return(invisible(FALSE))
  }
  dir.create(RUTAS$raw_bcch, showWarnings = FALSE, recursive = TRUE)
  utils::write.csv(nuevo[order(nuevo$especie, nuevo$mes), ], ruta_bcch_export(),
                   row.names = FALSE, fileEncoding = "UTF-8")
  message("Ajuste Banco Central revisado: exportaciones de fruta hasta ", format(max(nuevo$mes), "%Y-%m"), ".")
  invisible(TRUE)
}
