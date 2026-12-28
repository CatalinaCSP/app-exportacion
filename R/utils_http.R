# Descargas HTTP robustas --------------------------------------------------------
# En algunos Windows, el curl de R (schannel) falla el TLS con datos.gob.cl.
# Por eso se intenta primero con httr y, si falla, con wininet (Windows) o con
# el curl del sistema.

armar_url <- function(url, query = list()) {
  if (length(query) == 0) return(url)
  q <- paste0(names(query), "=", vapply(query, function(v) utils::URLencode(as.character(v), reserved = TRUE), ""),
              collapse = "&")
  paste0(url, if (grepl("\\?", url)) "&" else "?", q)
}

MENSAJE_BLOQUEO <- "datos.gob.cl bloqueó la descarga automática"

# Falla si la respuesta es el desafío anti-bots (AWS WAF, datos.gob.cl desde dic-2026: 202
# sin contenido) o si el archivo llegó vacío. El bloqueo no se intenta saltar: hay que bajar
# el archivo desde el navegador.
revisar_descarga <- function(encabezados, destino, estado, url) {
  if (!is.null(encabezados[["x-amzn-waf-action"]])) stop(MENSAJE_BLOQUEO, call. = FALSE)
  if (!file.exists(destino) || file.size(destino) == 0) {
    stop(sprintf("el archivo llegó vacío (HTTP %d) desde %s", estado, url), call. = FALSE)
  }
  invisible(TRUE)
}

descargar_url <- function(url, destino, query = list(), headers = character(), timeout = 300) {
  url_completa <- armar_url(url, query)
  ok <- tryCatch({
    r <- httr::GET(url_completa, httr::add_headers(.headers = headers),
                   httr::write_disk(destino, overwrite = TRUE), httr::timeout(timeout))
    if (httr::status_code(r) >= 400) {
      stop(sprintf("HTTP %d en %s", httr::status_code(r), url), call. = FALSE)
    }
    revisar_descarga(httr::headers(r), destino, httr::status_code(r), url)
    TRUE
  }, error = function(e) {
    # Errores definitivos: no se reintenta con otro método
    if (grepl("^HTTP [0-9]+|^el archivo llegó vacío", conditionMessage(e)) ||
        identical(conditionMessage(e), MENSAJE_BLOQUEO)) stop(e)
    FALSE
  })
  if (ok) return(invisible(destino))

  old <- options(timeout = max(timeout, getOption("timeout")))
  on.exit(options(old), add = TRUE)
  metodo <- if (.Platform$OS.type == "windows") "wininet" else "libcurl"
  res <- tryCatch(suppressWarnings(
    utils::download.file(url_completa, destino, mode = "wb", quiet = TRUE,
                         method = metodo, headers = if (length(headers)) headers else NULL)
  ), error = function(e) 1L)
  if (identical(res, 0L) && file.exists(destino) && file.size(destino) > 0) return(invisible(destino))

  if (nzchar(Sys.which("curl"))) {
    h <- unlist(lapply(names(headers), function(n) c("-H", shQuote(paste0(n, ": ", headers[[n]])))))
    st <- system2("curl", c("-sSfL", "-m", timeout, h, "-o", shQuote(destino), shQuote(url_completa)))
    if (identical(st, 0L) && file.exists(destino) && file.size(destino) > 0) return(invisible(destino))
  }
  # Los respaldos no ven el encabezado del desafío anti-bots: un archivo vacío también falla
  if (file.exists(destino) && file.size(destino) == 0) {
    stop("el archivo llegó vacío desde ", url, " (puede ser el bloqueo de descargas automáticas)", call. = FALSE)
  }
  stop("No se pudo descargar ", url)
}

# Ejecuta f() hasta `intentos` veces, esperando cada vez más entre intentos.
# Útil para servicios que fallan de forma intermitente.
con_reintentos <- function(f, intentos = 3, espera = 5) {
  for (i in seq_len(intentos)) {
    r <- tryCatch(f(), error = function(e) e)
    if (!inherits(r, "error")) return(r)
    if (i < intentos) {
      message("  falló el intento ", i, " (", conditionMessage(r), "); reintento en ", espera * i, " s")
      Sys.sleep(espera * i)
    }
  }
  stop(r)
}

leer_json_url <- function(url, query = list(), headers = character(), ...) {
  f <- tempfile(fileext = ".json")
  on.exit(unlink(f), add = TRUE)
  descargar_url(url, f, query = query, headers = headers)
  # El BCCh responde en Latin-1 (p. ej. "Dólar"); mindicador.cl, en UTF-8.
  txt <- rawToChar(readBin(f, "raw", file.size(f)))
  if (!validUTF8(txt)) txt <- iconv(txt, from = "latin1", to = "UTF-8")
  Encoding(txt) <- "UTF-8"
  jsonlite::fromJSON(txt, ...)
}
