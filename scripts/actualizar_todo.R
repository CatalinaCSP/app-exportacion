# Ejecuta el flujo completo: descarga -> dataset -> modelo.
# Uso (desde la raíz del proyecto):
#   Rscript scripts/actualizar_todo.R            # reentrena solo si hay datos nuevos
#   Rscript scripts/actualizar_todo.R --forzar   # reconstruye y reentrena siempre
#
# Pensado para correr solo una vez al mes (Programador de tareas de Windows o cron;
# ver README). Solo descarga los meses de Aduanas que aún no están en caché. Si no
# llegó ningún mes nuevo (ni cambió ODEPA), no reconstruye el dataset ni reentrena:
# termina en segundos. Todo queda registrado en logs/actualizacion_AAAAMM.log.
# La app en línea toma los datos nuevos sola (revisa la fecha de los archivos), sin
# reiniciarla. Termina con código de error si algún paso falla.

forzar <- "--forzar" %in% commandArgs(trailingOnly = TRUE)

dir.create("logs", showWarnings = FALSE)
archivo_log <- file.path("logs", paste0("actualizacion_", format(Sys.Date(), "%Y%m"), ".log"))
con_log <- file(archivo_log, open = "at", encoding = "UTF-8")
registrar <- function(...) {
  linea <- paste0(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "  ", paste0(...))
  writeLines(linea, con_log); flush(con_log); message(linea)
}

# Huella de los datos de entrada: nombres, tamaños y fechas de los agregados
# mensuales de Aduanas y de los CSV de ODEPA. Si no cambia, el modelo está al día.
huella_datos <- function() {
  f <- c(list.files("data/processed/aduanas_mensual", full.names = TRUE),
         setdiff(list.files("data/raw/odepa", pattern = "\\.csv$", full.names = TRUE),
                 "data/raw/odepa/PLANTILLA_odepa.csv"))
  i <- file.info(f)
  paste(basename(f), i$size, format(i$mtime, "%Y%m%d%H%M%S"), collapse = "\n")
}
archivo_huella <- "models/huella_datos.txt"

correr <- function(s) {
  registrar("Inicio ", s)
  source(s, encoding = "UTF-8", local = new.env())
  registrar("Fin ", s)
}

ok <- tryCatch({
  registrar("==== Actualización", if (forzar) " (forzada)" else "")
  correr("scripts/01_descargar_aduanas.R")
  correr("scripts/02_descargar_tipo_cambio.R")

  huella <- huella_datos()
  al_dia <- !forzar && file.exists("data/processed/dataset.rds") && file.exists("models/modelo.rds") &&
    file.exists(archivo_huella) && identical(paste(readLines(archivo_huella, encoding = "UTF-8"), collapse = "\n"), huella)

  if (al_dia) {
    registrar("Sin meses nuevos de Aduanas ni cambios en ODEPA: el modelo ya está al día, no se reentrena.")
  } else {
    correr("scripts/03_construir_dataset.R")
    correr("scripts/04_entrenar_modelo.R")
    writeLines(huella, archivo_huella, useBytes = TRUE)
    d <- readRDS("data/processed/dataset.rds")
    registrar("Modelo actualizado. Datos hasta ", format(max(d$mes), "%Y-%m"), ".")
  }
  TRUE
}, error = function(e) {
  registrar("ERROR: ", conditionMessage(e))
  FALSE
})

registrar("==== Fin (", if (ok) "ok" else "con errores", ")")
close(con_log)
if (!ok) quit(status = 1)
