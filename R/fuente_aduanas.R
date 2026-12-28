# Servicio Nacional de Aduanas: registros de exportación (DUS) ----------------
# Fuente: datos.gob.cl, organización "servicio_nacional_de_aduanas",
# conjuntos "registro(s)-de-exportacion(es)-AAAA". Un .rar por mes con un .txt
# sin encabezado, separado por ";", 84 campos, coma decimal, latin-1.
# Posiciones según "Metadata Exportaciones.xlsx" (61 campos DUS + 23 del ítem).

ADUANAS_N_CAMPOS <- 84
ADUANAS_COLUMNAS <- c(
  fecha     = 1,   # FECHAACEPT (DDMMAAAA)
  pais      = 21,  # GLOSAPAISDESTINO
  modalidad = 34,  # MODALIDADVENTA (1 = a firme; el resto bajo condición / consignación)
  codigo    = 70,  # CODIGOARANCEL
  unidad    = 71,  # UNIDADMEDIDA (6 = kilo neto)
  cantidad  = 72,  # CANTIDADMERCANCIA
  fob       = 74   # FOBUS (US$)
)
ADUANAS_CKAN <- "https://datos.gob.cl/api/3/action"
MESES_ABREV <- c("ene", "feb", "mar", "abr", "may", "jun",
                 "jul", "ago", "sep", "oct", "nov", "dic")

num_coma <- function(x) suppressWarnings(as.numeric(sub(",", ".", x, fixed = TRUE)))

# Lee un .txt mensual y lo agrega a especie x país x mes ----------------------
# Algunas descripciones de producto traen ";" dentro del texto, lo que deja filas
# con más de 84 campos. Por eso no se usa un lector tabular (fread se detiene en
# la primera fila irregular): se leen las líneas, se prefiltran las de fruta y,
# en las filas irregulares, el código arancelario se ubica por su contenido.
separar_fila_aduanas <- function(campos) {
  n <- length(campos)
  if (n == ADUANAS_N_CAMPOS) return(campos[ADUANAS_COLUMNAS])
  if (n < ADUANAS_N_CAMPOS) return(rep(NA_character_, length(ADUANAS_COLUMNAS)))
  # Fila irregular: los campos del DUS (1-61) no traen texto libre antes del 34,
  # pero el ítem sí; se busca un código 08xxxxxx seguido de unidad.
  desde <- ADUANAS_COLUMNAS[["codigo"]]
  cand <- which(seq_len(n) >= desde & grepl("^08[0-9]{6}$", campos))
  if (length(cand) == 0) return(rep(NA_character_, length(ADUANAS_COLUMNAS)))
  i <- cand[1]
  off <- ADUANAS_COLUMNAS - ADUANAS_COLUMNAS[["codigo"]]
  out <- campos[ADUANAS_COLUMNAS]
  item <- names(ADUANAS_COLUMNAS) %in% c("codigo", "unidad", "cantidad", "fob")
  out[item] <- campos[i + off[item]]
  out
}

agregar_txt_aduanas <- function(ruta_txt) {
  lineas <- readLines(ruta_txt, encoding = "latin1", warn = FALSE)
  if (length(lineas) == 0) stop("Archivo vacío: ", basename(ruta_txt))
  n_campos <- length(strsplit(lineas[1], ";", fixed = TRUE)[[1]]) + grepl(";$", lineas[1])
  if (n_campos < ADUANAS_N_CAMPOS) {
    stop("El archivo ", basename(ruta_txt), " tiene ", n_campos, " campos; se esperaban ",
         ADUANAS_N_CAMPOS, ". Revisa ADUANAS_COLUMNAS con la metadata de ese año.")
  }
  # Prefiltro rápido: líneas con algún código arancelario de los capítulos 0804-0810
  lineas <- lineas[grepl(";080[4-9][0-9]{4};|;0810[0-9]{4};", lineas)]
  if (length(lineas) == 0) return(NULL)
  # strsplit omite el último campo si está vacío: se agrega un espacio al final
  campos <- strsplit(paste0(lineas, " "), ";", fixed = TRUE)
  m <- do.call(rbind, lapply(campos, separar_fila_aduanas))
  d <- as.data.frame(m, stringsAsFactors = FALSE)
  names(d) <- names(ADUANAS_COLUMNAS)
  d[] <- lapply(d, trimws)
  # Algunas declaraciones traen la «Ñ» dañada de origen: el primer byte de su UTF-8 (C3,
  # que en latin-1 es «Ã») seguido de un «?» (feb-2026: «ESPAÃ?A», 111 t que caían en
  # «Otros»). Es la única letra con tilde en los nombres de país, así que se lee como «N».
  d$pais <- normalizar_pais(gsub("\u00c3\\?", "N", d$pais))

  d$especie <- asignar_especie(d$codigo)
  d <- d[!is.na(d$especie) & d$unidad %in% "6", ]
  d$kilos <- num_coma(d$cantidad)
  d$fob   <- num_coma(d$fob)
  d$fecha <- as.Date(d$fecha, format = "%d%m%Y")
  d <- d[!is.na(d$kilos) & !is.na(d$fob) & d$kilos > 0 & d$fob > 0, ]
  precio <- d$fob / d$kilos
  d <- d[precio >= LIMPIEZA$fob_kg_min & precio <= LIMPIEZA$fob_kg_max, ]
  if (nrow(d) == 0) return(NULL)

  # Cada archivo corresponde a un mes de publicación: se usa el mes predominante
  meses <- format(d$fecha, "%Y-%m")
  mes_archivo <- names(sort(table(meses), decreasing = TRUE))[1]

  d |>
    dplyr::mutate(firme = modalidad %in% "1") |>
    dplyr::group_by(especie, pais) |>
    dplyr::summarise(
      kilos_firme = sum(kilos[firme]),  # antes de "kilos": summarise reemplaza la columna en orden
      kilos       = sum(kilos),
      fob         = sum(fob),
      registros   = dplyr::n(),
      .groups = "drop"
    ) |>
    dplyr::mutate(mes = as.Date(paste0(mes_archivo, "-01")), .before = 1)
}

# Extrae un .rar (o .zip) a una carpeta temporal --------------------------------
extraer_archivo <- function(ruta, destino = tempfile("aduanas_")) {
  dir.create(destino, showWarnings = FALSE, recursive = TRUE)
  # En Windows el tar del sistema (bsdtar/libarchive) abre .rar; el de Git/Rtools no.
  tar_win <- "C:/Windows/System32/tar.exe"
  if (file.exists(tar_win)) {
    status <- system2(tar_win, c("-xf", shQuote(ruta), "-C", shQuote(destino)))
  } else if (nzchar(Sys.which("bsdtar"))) {
    status <- system2("bsdtar", c("-xf", shQuote(ruta), "-C", shQuote(destino)))
  } else if (nzchar(Sys.which("unrar"))) {
    status <- system2("unrar", c("x", "-o+", shQuote(ruta), paste0(shQuote(destino), "/")))
  } else {
    stop("No encontré cómo descomprimir .rar: instala bsdtar (libarchive) o unrar.")
  }
  if (!identical(status, 0L) && !identical(status, 0)) stop("Falló la descompresión de ", ruta)
  list.files(destino, pattern = "\\.txt$", full.names = TRUE, recursive = TRUE,
             ignore.case = TRUE)
}

# Procesa un archivo local (.rar, .zip o .txt) y guarda su agregado en caché ----
procesar_archivo_aduanas <- function(ruta, nombre_cache = NULL) {
  dir.create(RUTAS$aduanas_mes, showWarnings = FALSE, recursive = TRUE)
  if (is.null(nombre_cache)) {
    nombre_cache <- paste0(tools::file_path_sans_ext(basename(ruta)), ".csv")
  }
  destino_cache <- file.path(RUTAS$aduanas_mes, nombre_cache)
  if (file.exists(destino_cache)) return(invisible(destino_cache))

  if (grepl("\\.txt$", ruta, ignore.case = TRUE)) {
    txts <- ruta
    tmp <- NULL
  } else {
    tmp <- tempfile("aduanas_")
    txts <- extraer_archivo(ruta, tmp)
  }
  on.exit(if (!is.null(tmp)) unlink(tmp, recursive = TRUE), add = TRUE)
  if (length(txts) == 0) stop("No hay .txt dentro de ", ruta)

  agg <- dplyr::bind_rows(lapply(txts, agregar_txt_aduanas))
  agg$archivo <- basename(ruta)
  utils::write.csv(agg, destino_cache, row.names = FALSE, fileEncoding = "UTF-8")
  message("  ok: ", basename(ruta), " -> ", nrow(agg), " filas (", format(agg$mes[1], "%Y-%m"), ")")
  invisible(destino_cache)
}

# Catálogo de archivos mensuales disponibles en datos.gob.cl --------------------
catalogo_aduanas <- function(anios) {
  out <- lapply(anios, function(anio) {
    js <- leer_json_url(paste0(ADUANAS_CKAN, "/package_search"),
                        query = list(q = paste("exportacion", anio),
                                     fq = "organization:servicio_nacional_de_aduanas",
                                     rows = 50))
    pk <- js$result$results
    i <- which(grepl(paste0("^registros?-de-exportacion(es)?-", anio, "$"), pk$name))
    if (length(i) == 0) return(NULL)
    rec <- pk$resources[[i[1]]]
    # "expo" y no "export": junio de 2018 se llama "2018 JUN EXPO" (y sus anexos
    # "EXPO BUL" / "EXPO DTRAN", por eso se excluye "bul" y no solo "bulto")
    rec <- rec[grepl("expo", rec$name, ignore.case = TRUE) &
               !grepl("bul|transp|dtran|metadata", rec$name, ignore.case = TRUE) &
               tolower(rec$format) %in% c("rar", "zip"), c("name", "url")]
    if (nrow(rec) == 0) return(NULL)
    nm <- tolower(iconv(rec$name, to = "ASCII//TRANSLIT"))
    rec$mes_num <- vapply(nm, function(x) {
      hit <- which(vapply(MESES_ABREV, function(m) grepl(paste0("\\b", m), x), logical(1)))
      if (length(hit)) hit[1] else NA_integer_
    }, integer(1))
    rec$anio <- anio
    rec[!is.na(rec$mes_num), ]
  })
  dplyr::bind_rows(out)
}

# Descarga y agrega los meses pedidos (sin guardar los .txt de ~90 MB) ----------
descargar_aduanas <- function(anios, guardar_rar = FALSE) {
  cat_ <- catalogo_aduanas(anios)
  if (nrow(cat_) == 0) stop("No encontré archivos de Aduanas para ", paste(anios, collapse = ", "))
  message("Aduanas: ", nrow(cat_), " archivos mensuales en el catálogo")
  # Meses ya guardados, también los procesados a mano con otro nombre de archivo
  ya <- meses_aduanas_guardados()
  for (k in seq_len(nrow(cat_))) {
    nombre <- sprintf("aduanas_%d_%02d.csv", cat_$anio[k], cat_$mes_num[k])
    mes_k <- sprintf("%d-%02d", cat_$anio[k], cat_$mes_num[k])
    if (file.exists(file.path(RUTAS$aduanas_mes, nombre)) || mes_k %in% ya) next
    ext <- tools::file_ext(cat_$url[k])
    destino <- if (guardar_rar) {
      file.path(RUTAS$raw_aduanas, sprintf("exportaciones_%d_%02d.%s", cat_$anio[k], cat_$mes_num[k], ext))
    } else tempfile(fileext = paste0(".", ext))
    res <- tryCatch({
      if (!file.exists(destino)) {
        descargar_url(cat_$url[k], destino)
      }
      procesar_archivo_aduanas(destino, nombre)
    }, error = function(e) {
      warning("No se pudo procesar ", cat_$name[k], ": ", conditionMessage(e), call. = FALSE)
      # Al registro de la actualización (scripts/actualizar_todo.R): qué mes falta y cómo traerlo
      message("Aduanas no disponible: ", mes_k, " (", conditionMessage(e), "). Bájalo desde el navegador: ",
              cat_$url[k], " y déjalo en ", RUTAS$raw_aduanas, "/; la próxima actualización lo procesa.")
      NULL
    })
    if (!guardar_rar) unlink(destino)
  }
  invisible(cat_)
}

# Meses («AAAA-MM») que ya tienen un agregado guardado, se llame como se llame el archivo
meses_aduanas_guardados <- function(carpeta = RUTAS$aduanas_mes) {
  archivos <- list.files(carpeta, pattern = "\\.csv$", full.names = TRUE)
  unique(unlist(lapply(archivos, function(f) {
    m <- utils::read.csv(f, fileEncoding = "UTF-8", stringsAsFactors = FALSE, nrows = 1)$mes
    if (length(m)) substr(m, 1, 7) else character(0)
  })))
}

# Une todos los agregados mensuales en caché ------------------------------------
leer_cache_aduanas <- function() {
  archivos <- list.files(RUTAS$aduanas_mes, pattern = "\\.csv$", full.names = TRUE)
  if (length(archivos) == 0) return(NULL)
  d <- dplyr::bind_rows(lapply(archivos, function(f) {
    x <- utils::read.csv(f, fileEncoding = "UTF-8", stringsAsFactors = FALSE)
    x$mes <- as.Date(x$mes)
    x
  }))
  # Si un mismo mes viene de dos archivos (descargado y manual), se usa uno solo
  uno_por_mes <- dplyr::distinct(d, mes, archivo) |>
    dplyr::arrange(mes, archivo) |>
    dplyr::distinct(mes, .keep_all = TRUE)
  dplyr::semi_join(d, uno_por_mes, by = c("mes", "archivo"))
}
