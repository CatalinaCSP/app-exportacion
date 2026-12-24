# Descarga los registros de exportación de Aduanas (datos.gob.cl) y guarda,
# por cada mes, un agregado especie x país en data/processed/aduanas_mensual/.
# Los .txt originales (~90 MB/mes) no se guardan.
#
# Uso (desde la raíz del proyecto):
#   Rscript scripts/01_descargar_aduanas.R            # 2015 al año actual
#   Rscript scripts/01_descargar_aduanas.R 2022 2025  # rango de años
#
# También procesa los .rar/.zip/.txt que dejes a mano en data/raw/aduanas/ y, al final,
# baja el Boletín de fruta de ODEPA: el valor final por país
# (data/raw/odepa_historico/valor_final_odepa.csv) y los meses que Aduanas aún no publica
# (data/raw/odepa/boletin_odepa.csv).

source("scripts/_cargar.R")

# Solo los años: cuando lo llama actualizar_todo.R --forzar, también ve «--forzar»
# (antes daba el aviso «NAs introducidos por coerción»)
args <- commandArgs(trailingOnly = TRUE)
args <- as.integer(args[grepl("^[0-9]{4}$", args)])
anios <- if (length(args) >= 2) seq(args[1], args[2]) else 2015:as.integer(format(Sys.Date(), "%Y"))

# 1) Archivos dejados manualmente
locales <- list.files(RUTAS$raw_aduanas, pattern = "\\.(rar|zip|txt)$", full.names = TRUE,
                      ignore.case = TRUE)
for (f in locales) {
  tryCatch(procesar_archivo_aduanas(f),
           error = function(e) warning(basename(f), ": ", conditionMessage(e), call. = FALSE))
}

# 2) Descarga desde datos.gob.cl
for (a in anios) {
  message("== Año ", a)
  tryCatch(descargar_aduanas(a),
           error = function(e) warning("Año ", a, ": ", conditionMessage(e), call. = FALSE))
}

d <- leer_cache_aduanas()
message("Listo: ", length(unique(d$mes)), " meses entre ",
        format(min(d$mes), "%Y-%m"), " y ", format(max(d$mes), "%Y-%m"))

# 3) ODEPA: valor final por país y meses que Aduanas aún no publica
descargar_odepa(max(d$mes))
