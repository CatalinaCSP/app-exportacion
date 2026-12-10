# Descarga el dólar observado.
#
# Credenciales opcionales en .Renviron (copia .Renviron.example):
#   BCCH_USER / BCCH_PASS  -> API Banco Central (si faltan, se usa mindicador.cl)

source("scripts/_cargar.R")

desde <- "2014-01-01"

tc <- descargar_tipo_cambio(desde = desde)
message("Tipo de cambio: ", nrow(tc), " meses (", format(min(tc$mes), "%Y-%m"), " a ",
        format(max(tc$mes), "%Y-%m"), ")")
