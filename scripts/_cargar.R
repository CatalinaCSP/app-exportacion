# Carga paquetes y funciones del proyecto. Ejecutar los scripts desde la raíz
# del proyecto (donde está app.R), p. ej.: Rscript scripts/02_procesar_datos.R
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(lubridate)
})
if (file.exists(".Renviron")) readRenviron(".Renviron")
for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f, encoding = "UTF-8")
