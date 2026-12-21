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

descargar_url <- function(url, destino, query = list(), headers = character(), timeout = 300) {
  url_completa <- armar_url(url, query)
  ok <- tryCatch({
    r <- httr::GET(url_completa, httr::add_headers(.headers = headers),
                   httr::write_disk(destino, overwrite = TRUE), httr::timeout(timeout))
    if (httr::status_code(r) >= 400) {
      stop(sprintf("HTTP %d en %s", httr::status_code(r), url), call. = FALSE)
    }
    TRUE
  }, error = function(e) {
    if (grepl("^HTTP [0-9]+", conditionMessage(e))) stop(e)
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
    if (identical(st, 0L)) return(invisible(destino))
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
