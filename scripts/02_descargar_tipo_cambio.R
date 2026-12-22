# Descarga del Banco Central: el dólar observado y las exportaciones de fruta por
# producto (valor final con IVV, para el ajuste del precio; R/fuente_bcch_exportaciones.R).
# Y de Eurostat: las importaciones de la UE por origen, para ver la competencia
# (R/fuente_eurostat.R).
#
# Credenciales opcionales en .Renviron (copia .Renviron.example):
#   BCCH_USER / BCCH_PASS  -> API Banco Central (si faltan, se usa mindicador.cl)

source("scripts/_cargar.R")

desde <- "2014-01-01"

tc <- descargar_tipo_cambio(desde = desde)
message("Tipo de cambio: ", nrow(tc), " meses (", format(min(tc$mes), "%Y-%m"), " a ",
        format(max(tc$mes), "%Y-%m"), ")")

# Exportaciones de fruta (solo se reemplaza lo guardado si hubo revisiones relevantes)
descargar_exportaciones_bcch()

# Importaciones de la UE por origen (Eurostat): competencia que muestra el Histórico.
# El modelo no la usa, así que no obliga a reentrenar; si Eurostat no responde, se
# conservan los datos guardados.
descargar_importaciones_ue()
