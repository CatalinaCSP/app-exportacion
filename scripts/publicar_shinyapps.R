# Publica el dashboard en shinyapps.io (o Posit Connect) con rsconnect.
#
# Una vez: crear la cuenta en https://www.shinyapps.io, copiar el token desde
# Account > Tokens y ejecutar en R:
#   rsconnect::setAccountInfo(name = "<cuenta>", token = "<token>", secret = "<secreto>")
#
# Cada mes, después de `Rscript scripts/actualizar_todo.R`:
#   Rscript scripts/publicar_shinyapps.R
#
# En shinyapps.io los archivos del servidor no se guardan entre reinicios: los datos
# nuevos se suben volviendo a publicar. Solo se envía lo que la app necesita (unos
# 15 MB): ni los datos crudos (salvo Eurostat, que el Histórico lee directo) ni los
# scripts de descarga.

nombre_app <- Sys.getenv("NOMBRE_APP", "precios-exportacion-fruta")

archivos <- c(
  "app.R",
  list.files("R", pattern = "\\.R$", full.names = TRUE),
  list.files("modules", pattern = "\\.R$", full.names = TRUE),
  list.files("www", recursive = TRUE, full.names = TRUE),
  "data/processed/dataset.rds",
  "models/modelo.rds",
  "models/pronosticos.rds",
  "data/raw/eurostat/importaciones_ue.csv",  # competencia en la UE (pestaña Histórico)
  "data/raw/odepa_historico/variedades_odepa.csv"  # precio por variedad (pestaña Histórico)
)
faltan <- archivos[!file.exists(archivos)]
if (length(faltan)) stop("Faltan archivos (corre antes scripts/actualizar_todo.R): ", paste(faltan, collapse = ", "))

rsconnect::deployApp(appDir = ".", appFiles = archivos, appName = nombre_app,
                     appTitle = "Precios de exportación de fruta", forceUpdate = TRUE)
