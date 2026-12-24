# ODEPA: complemento para los meses que Aduanas aún no publica --------------------
# ODEPA elabora sus cifras de exportación a partir de los mismos registros de
# Aduanas (mismos kilos), así que aquí se usa solo para rellenar especie-país-mes que
# no estén en la base de Aduanas. Aduanas siempre tiene prioridad.
#
# Dos vías, que terminan en el mismo formato (ver PLANTILLA_odepa.csv):
#   1. Automática: descargar_odepa() baja el Excel «Exportaciones» del último Boletín de
#      fruta (sale cerca del día 25 con el mes anterior, unos días antes que Aduanas en
#      datos.gob.cl) y guarda en data/raw/odepa/boletin_odepa.csv solo los meses
#      posteriores al último de Aduanas. La llama scripts/01_descargar_aduanas.R.
#   2. Manual: cualquier otro .csv o .xlsx en data/raw/odepa/ con estas columnas:
#        especie  (igual que en ESPECIES$especie, p. ej. "Cereza")
#        pais     (país de destino, p. ej. "CHINA"; se pasa a mayúsculas sin tildes)
#        anio, mes (numéricos)
#        kilos    (kilos netos)  -- o "toneladas"
#        fob_usd  (valor FOB en US$) -- o "fob_miles_usd"
#
# Ojo: en los meses antiguos el FOB de ODEPA no es el declarado sino el valor final
# (incorpora los IVV; coincide con el Banco Central). Por eso solo se usan meses que
# Aduanas aún no publica: esos todavía no tienen ajustes y valen lo mismo en ambas.

ODEPA_BOLETIN  <- "https://www.odepa.gob.cl/publicaciones/boletines/boletin-de-fruta-%s-%d"
ODEPA_ARCHIVO  <- "boletin_odepa.csv"   # dentro de RUTAS$raw_odepa
MESES_NOMBRE   <- c("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
                    "agosto", "septiembre", "octubre", "noviembre", "diciembre")

leer_odepa <- function() {
  archivos <- list.files(RUTAS$raw_odepa, pattern = "\\.(csv|xlsx|xls)$", full.names = TRUE,
                         ignore.case = TRUE)
  archivos <- archivos[!grepl("PLANTILLA", basename(archivos))]
  if (length(archivos) == 0) return(NULL)

  d <- dplyr::bind_rows(lapply(archivos, function(f) {
    x <- if (grepl("\\.csv$", f, ignore.case = TRUE)) {
      utils::read.csv(f, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
    } else readxl::read_excel(f)
    x <- janitor::clean_names(as.data.frame(x))
    if (!"kilos" %in% names(x) && "toneladas" %in% names(x)) x$kilos <- x$toneladas * 1000
    if (!"fob_usd" %in% names(x) && "fob_miles_usd" %in% names(x)) x$fob_usd <- x$fob_miles_usd * 1000
    faltan <- setdiff(c("especie", "pais", "anio", "mes", "kilos", "fob_usd"), names(x))
    if (length(faltan)) stop(basename(f), ": faltan columnas ", paste(faltan, collapse = ", "))
    if (nrow(x) == 0) return(NULL)
    data.frame(mes = as.Date(sprintf("%d-%02d-01", as.integer(x$anio), as.integer(x$mes))),
               especie = x$especie, pais = normalizar_pais(x$pais),
               kilos = as.numeric(x$kilos), fob = as.numeric(x$fob_usd),
               kilos_firme = NA_real_, registros = NA_integer_, archivo = basename(f))
  }))
  if (nrow(d) == 0) return(NULL)
  d[!is.na(d$kilos) & d$kilos > 0 & !is.na(d$fob), ]
}

# Busca el boletín más reciente (este mes o hasta `meses_atras` antes) y devuelve la URL
# de su Excel «Exportaciones». Un boletín que aún no sale redirige a una página de error,
# sin ese enlace.
buscar_boletin_odepa <- function(hoy = Sys.Date(), meses_atras = 3) {
  for (k in 0:meses_atras) {
    m <- lubridate::floor_date(hoy, "month") %m-% months(k)
    pagina <- sprintf(ODEPA_BOLETIN, MESES_NOMBRE[lubridate::month(m)], lubridate::year(m))
    f <- tempfile(fileext = ".html")
    html <- tryCatch({
      descargar_url(pagina, f, timeout = 60)
      paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    }, error = function(e) "")
    unlink(f)
    url <- regmatches(html, regexec('href="([^"]+)"[^>]*>\\s*Exportaciones\\s*</a>', html))[[1]]
    if (length(url) == 2) return(list(url = url[2], boletin = m, pagina = pagina))
  }
  stop("no encontré el Boletín de fruta de ODEPA de los últimos ", meses_atras + 1, " meses")
}

# Lee el Excel «Exportaciones» del boletín y lo agrega a especie x país x mes, en el
# formato de la plantilla. Usa la hoja de los años más recientes («2025-2026»).
leer_excel_boletin_odepa <- function(ruta) {
  hojas <- readxl::excel_sheets(ruta)
  hasta <- suppressWarnings(as.integer(sub(".*?([0-9]{4})\\s*$", "\\1", hojas)))
  if (all(is.na(hasta))) stop("hojas inesperadas en el Excel de ODEPA: ", paste(hojas, collapse = ", "))
  x <- readxl::read_excel(ruta, sheet = hojas[which.max(hasta)], col_types = "text")
  x <- janitor::clean_names(as.data.frame(x))
  faltan <- setdiff(c("fecha", "pais", "codigo_producto", "volumen_ton", "valor_usd_fob"), names(x))
  if (length(faltan)) stop("al Excel de ODEPA le faltan columnas: ", paste(faltan, collapse = ", "))
  serial <- suppressWarnings(as.numeric(x$fecha))
  x$mes <- if (all(!is.na(serial))) as.Date(serial, origin = "1899-12-30") else as.Date(x$fecha)
  x$mes <- lubridate::floor_date(x$mes, "month")
  x$especie <- asignar_especie(x$codigo_producto)
  x$kilos <- suppressWarnings(as.numeric(x$volumen_ton)) * 1000
  x$fob   <- suppressWarnings(as.numeric(x$valor_usd_fob))
  x <- x[!is.na(x$especie) & !is.na(x$mes) & !is.na(x$kilos) & x$kilos > 0 & !is.na(x$fob), ]
  x |>
    dplyr::mutate(pais = normalizar_pais(pais)) |>
    dplyr::group_by(especie, pais, mes) |>
    dplyr::summarise(kilos = sum(kilos), fob_usd = round(sum(fob), 2), .groups = "drop") |>
    dplyr::transmute(especie, pais, anio = lubridate::year(mes), mes = lubridate::month(mes),
                     kilos = round(kilos, 1), fob_usd) |>
    dplyr::arrange(anio, mes, especie, pais)
}

# Deja en ODEPA_ARCHIVO los meses del boletín posteriores a `ultimo_aduanas`. Si no hay
# ninguno, borra el archivo. Solo lo reescribe si cambia (así actualizar_todo.R no
# reentrena por nada). Si ODEPA no responde, deja el archivo anterior y sigue.
descargar_odepa <- function(ultimo_aduanas, archivo = file.path(RUTAS$raw_odepa, ODEPA_ARCHIVO)) {
  tryCatch({
    b <- con_reintentos(function() buscar_boletin_odepa())
    xlsx <- tempfile(fileext = ".xlsx")
    on.exit(unlink(xlsx), add = TRUE)
    con_reintentos(function() descargar_url(b$url, xlsx))
    o <- leer_excel_boletin_odepa(xlsx)
    hasta <- max(as.Date(sprintf("%d-%02d-01", o$anio, o$mes)))
    o <- o[as.Date(sprintf("%d-%02d-01", o$anio, o$mes)) > ultimo_aduanas, ]
    etiqueta <- paste0("ODEPA: boletín de ", MESES_NOMBRE[lubridate::month(b$boletin)], " ",
                       lubridate::year(b$boletin), " (datos hasta ", format(hasta, "%Y-%m"), ")")
    if (nrow(o) == 0) {
      if (file.exists(archivo)) file.remove(archivo)
      message(etiqueta, ": sin meses que Aduanas aún no publique")
      return(invisible(NULL))
    }
    tmp <- tempfile(fileext = ".csv")
    utils::write.csv(o, tmp, row.names = FALSE, fileEncoding = "UTF-8")
    if (!file.exists(archivo) || !identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(archivo)))) {
      dir.create(dirname(archivo), showWarnings = FALSE, recursive = TRUE)
      file.copy(tmp, archivo, overwrite = TRUE)
    }
    unlink(tmp)
    meses <- unique(sprintf("%d-%02d", o$anio, o$mes))
    message(etiqueta, ": ", nrow(o), " filas de ", paste(meses, collapse = ", "),
            ", que Aduanas aún no publica")
    invisible(o)
  }, error = function(e) {
    message("ODEPA no disponible (", conditionMessage(e), "); se deja lo que había en ", archivo)
    invisible(NULL)
  })
}
