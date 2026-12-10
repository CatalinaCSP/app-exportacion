# ODEPA: boletines de fruta fresca (complemento opcional) ------------------------
# ODEPA elabora sus cifras de exportación a partir de los mismos registros de
# Aduanas, así que aquí se usa solo para rellenar especie-país-mes que no estén
# en la base de Aduanas (por ejemplo, meses aún no publicados en datos.gob.cl).
#
# El formato de los boletines cambia entre ediciones. Copia las cifras a un
# .csv o .xlsx en data/raw/odepa/ con estas columnas (ver PLANTILLA_odepa.csv):
#   especie  (igual que en ESPECIES$especie, p. ej. "Cereza")
#   pais     (país de destino, p. ej. "CHINA")
#   anio, mes (numéricos)
#   kilos    (kilos netos)  -- o "toneladas"
#   fob_usd  (valor FOB en US$) -- o "fob_miles_usd"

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
    data.frame(mes = as.Date(sprintf("%d-%02d-01", as.integer(x$anio), as.integer(x$mes))),
               especie = x$especie, pais = toupper(x$pais),
               kilos = as.numeric(x$kilos), fob = as.numeric(x$fob_usd),
               kilos_firme = NA_real_, registros = NA_integer_, archivo = basename(f))
  }))
  d[!is.na(d$kilos) & d$kilos > 0 & !is.na(d$fob), ]
}
