# Instala los paquetes que usa el proyecto (solo los que falten).
# Las versiones exactas con que se desarrolló y probó están en renv.lock; para
# reproducirlas en otro equipo o servidor: renv::restore(lockfile = "renv.lock")
paquetes <- c("shiny", "bslib", "dplyr", "tidyr", "lubridate", "data.table", "readxl",
              "httr", "jsonlite", "janitor", "ranger", "highcharter", "DT",
              "rsconnect", "renv")  # publicar y fijar versiones
faltan <- paquetes[!vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltan)) install.packages(faltan) else message("Todos los paquetes están instalados")
