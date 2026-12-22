# Eurostat: importaciones de fruta de la Unión Europea por país de origen ------------
# Fuente para ver la competencia de Chile en Europa: toneladas y valor (euros) que la
# UE (27 países) importa cada mes desde cada país de fuera de la UE, por código
# arancelario de 6 dígitos (conjunto Comext DS-045409, sin clave, ~1,5 meses de atraso).
#
# Límites:
#   - el valor es el de aduana en la frontera de la UE (CIF, en euros): no se compara
#     con el FOB chileno en dólares, sino entre orígenes dentro de esta misma fuente;
#   - el Reino Unido no está (salió de la UE en 2020);
#   - la cereza casi no va a Europa (la competencia está en China): ahí sirve poco.
# Solo se muestra en el Histórico; el modelo no la usa.

EUROSTAT_URL <- "https://ec.europa.eu/eurostat/api/comext/dissemination/statistics/1.0/data/ds-045409"

# Códigos de 6 dígitos de cada especie en la nomenclatura de la UE. Mandarina: 0805.20
# hasta 2016 y 0805.21/22/29 desde 2017, igual que en Aduanas.
EUROSTAT_PRODUCTOS <- list(
  "Cereza" = "080929", "Uva de mesa" = "080610", "Arándano" = "081040", "Manzana" = "080810",
  "Pera" = "080830", "Kiwi" = "081050", "Ciruela" = "080940", "Durazno y nectarín" = "080930",
  "Palta" = "080440", "Mandarina" = c("080520", "080521", "080522", "080529"), "Limón" = "080550"
)

# Países de la UE y agregados: no son competencia (el comercio interno incluye
# reexportaciones, p. ej. Países Bajos)
EUROSTAT_NO_ORIGEN <- c("AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "ES", "FI", "FR", "GR", "HR",
                        "HU", "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK")

# Nombres en español de los orígenes frecuentes; los demás quedan con el nombre en
# inglés de Eurostat
NOMBRES_ORIGEN <- c(
  CL = "Chile", PE = "Perú", ZA = "Sudáfrica", NZ = "Nueva Zelanda", AR = "Argentina", BR = "Brasil",
  MA = "Marruecos", EG = "Egipto", IN = "India", US = "Estados Unidos", MX = "México", CO = "Colombia",
  KE = "Kenia", IL = "Israel", TR = "Turquía", MD = "Moldavia", RS = "Serbia", XS = "Serbia", UA = "Ucrania",
  AU = "Australia", UY = "Uruguay", CN = "China", IR = "Irán", TN = "Túnez", DO = "República Dominicana",
  CR = "Costa Rica", EC = "Ecuador", GB = "Reino Unido", "NA" = "Namibia", ZW = "Zimbabue", MK = "Macedonia del Norte",
  BA = "Bosnia y Herzegovina", AL = "Albania", ME = "Montenegro", XK = "Kosovo", CH = "Suiza", NO = "Noruega",
  TZ = "Tanzania", ET = "Etiopía", LB = "Líbano", JO = "Jordania", SY = "Siria", GE = "Georgia",
  UZ = "Uzbekistán", AZ = "Azerbaiyán", AM = "Armenia", PY = "Paraguay", BO = "Bolivia", GT = "Guatemala")

ruta_eurostat <- function() file.path("data/raw/eurostat", "importaciones_ue.csv")

# JSON-stat de Eurostat -> data.frame largo (una fila por celda con valor)
leer_jsonstat <- function(j) {
  dims <- unlist(j$id)
  cats <- lapply(dims, function(d) names(sort(unlist(j$dimension[[d]]$category$index))))
  names(cats) <- dims
  if (length(j$value) == 0) return(NULL)
  pos <- as.integer(names(j$value))  # posición plana; el último dim varía más rápido
  tam <- vapply(cats, length, integer(1))
  out <- data.frame(valor = unlist(j$value, use.names = FALSE))
  resto <- pos
  for (k in rev(seq_along(dims))) {
    out[[dims[k]]] <- cats[[k]][resto %% tam[k] + 1]
    resto <- resto %/% tam[k]
  }
  attr(out, "etiquetas_origen") <- unlist(j$dimension$partner$category$label)
  out
}

# Baja, por tramos de años, toneladas y valor importados por la UE desde cada país de
# fuera de la UE, sumados por especie
importaciones_ue_api <- function(desde = 2015, hasta = lubridate::year(Sys.Date())) {
  prod <- unlist(EUROSTAT_PRODUCTOS)
  especie_de <- stats::setNames(rep(names(EUROSTAT_PRODUCTOS), lengths(EUROSTAT_PRODUCTOS)), prod)
  tramos <- split(desde:hasta, ceiling(seq_along(desde:hasta) / 4))
  partes <- lapply(tramos, function(a) {
    q <- c(list(format = "JSON", freq = "M", reporter = "EU27_2020", flow = "1"),
           stats::setNames(as.list(prod), rep("product", length(prod))),
           list(indicators = "VALUE_IN_EUROS", indicators = "QUANTITY_IN_100KG",
                sinceTimePeriod = paste0(min(a), "-01"), untilTimePeriod = paste0(max(a), "-12")))
    j <- con_reintentos(function() leer_json_url(EUROSTAT_URL, query = q, simplifyVector = FALSE))
    leer_jsonstat(j)
  })
  etiquetas <- unlist(lapply(partes, attr, "etiquetas_origen"))
  d <- dplyr::bind_rows(partes)
  d <- d[grepl("^[A-Z]{2}$", d$partner) & !d$partner %in% EUROSTAT_NO_ORIGEN, ]
  d <- tidyr::pivot_wider(d, id_cols = c("partner", "product", "time"), names_from = "indicators",
                          values_from = "valor")
  d |>
    dplyr::mutate(especie = unname(especie_de[product]), mes = as.Date(paste0(time, "-01"))) |>
    dplyr::group_by(especie, origen = partner, mes) |>
    dplyr::summarise(toneladas = sum(QUANTITY_IN_100KG, na.rm = TRUE) / 10,
                     valor_eur = sum(VALUE_IN_EUROS, na.rm = TRUE), .groups = "drop") |>
    dplyr::filter(toneladas >= 1) |>
    dplyr::mutate(nombre = dplyr::coalesce(unname(NOMBRES_ORIGEN[origen]), unname(etiquetas[origen]), origen)) |>
    dplyr::arrange(especie, origen, mes)
}

leer_importaciones_ue <- function() {
  if (!file.exists(ruta_eurostat())) return(NULL)
  d <- utils::read.csv(ruta_eurostat(), stringsAsFactors = FALSE, fileEncoding = "UTF-8",
                       na.strings = "")  # "NA" es Namibia, no un dato faltante
  d$mes <- as.Date(d$mes)
  d
}

# Si Eurostat no responde, se conserva lo guardado: es contexto, no detiene la actualización
descargar_importaciones_ue <- function() {
  d <- tryCatch(importaciones_ue_api(), error = function(e) {
    message("Eurostat no respondió (", conditionMessage(e), "); se mantienen los datos guardados")
    NULL
  })
  if (is.null(d) || nrow(d) == 0) return(invisible(leer_importaciones_ue()))
  dir.create(dirname(ruta_eurostat()), showWarnings = FALSE, recursive = TRUE)
  utils::write.csv(d, ruta_eurostat(), row.names = FALSE, fileEncoding = "UTF-8", na = "")
  message("Eurostat: importaciones de la UE hasta ", format(max(d$mes), "%Y-%m"), " (",
          length(unique(d$origen)), " orígenes)")
  invisible(d)
}

# Orígenes a mostrar para una especie: los `n` de más volumen en los últimos 36 meses,
# más Chile siempre
origenes_principales <- function(imp, especie_, n = 5) {
  x <- imp[imp$especie == especie_ & imp$mes > max(imp$mes) %m-% months(36), ]
  if (nrow(x) == 0) return(character(0))
  v <- sort(tapply(x$toneladas, x$origen, sum), decreasing = TRUE)
  unique(c(utils::head(names(v), n), if ("CL" %in% x$origen) "CL"))
}
