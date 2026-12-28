# ODEPA: valor final por país y complemento de los meses que Aduanas aún no publica --
# ODEPA elabora sus cifras de exportación a partir de los mismos registros de Aduanas
# (mismos kilos). El Excel «Exportaciones» del Boletín de fruta (sale cerca del día 25
# con el mes anterior; desde 2015) se usa para dos cosas:
#
#   A. Valor final (ajuste del precio): en los meses con más de ~6 meses, el FOB de
#      ODEPA ya incorpora los Informes de Variación de Valor (IVV): es lo que se liquidó,
#      no lo que se estimó al embarcar. Por temporada suma lo mismo que el Banco Central,
#      pero viene por país y para las 11 especies. descargar_odepa() guarda la serie
#      completa por especie-país-mes en data/raw/odepa_historico/valor_final_odepa.csv
#      (en git: si ODEPA no responde se usa lo guardado). R/dataset.R calcula con ella
#      el factor de ajuste de cada especie-mercado-mes.
#   B. Complemento: los especie-país-mes posteriores al último mes de Aduanas, unos días
#      antes de que Aduanas los publique en datos.gob.cl. Aduanas siempre tiene prioridad.
#
# Para B hay dos vías, que terminan en el mismo formato (ver PLANTILLA_odepa.csv):
#   1. Automática: descargar_odepa() guarda en data/raw/odepa/boletin_odepa.csv solo los
#      meses posteriores al último de Aduanas. La llama scripts/01_descargar_aduanas.R.
#   2. Manual: cualquier otro .csv o .xlsx en data/raw/odepa/ con estas columnas:
#        especie  (igual que en ESPECIES$especie, p. ej. "Cereza")
#        pais     (país de destino, p. ej. "CHINA"; se pasa a mayúsculas sin tildes)
#        anio, mes (numéricos)
#        kilos    (kilos netos)  -- o "toneladas"
#        fob_usd  (valor FOB en US$) -- o "fob_miles_usd"
#
# Ojo: como en los meses antiguos el FOB de ODEPA es el valor final y no el declarado,
# para B solo se usan meses que Aduanas aún no publica: esos todavía no tienen ajustes y
# valen lo mismo en ambas.

ODEPA_BOLETIN  <- "https://www.odepa.gob.cl/publicaciones/boletines/boletin-de-fruta-%s-%d"
ODEPA_ARCHIVO  <- "boletin_odepa.csv"   # dentro de RUTAS$raw_odepa
ruta_odepa_historico <- function() file.path(RUTAS$raw_odepa_historico, "valor_final_odepa.csv")
# Serie por variedad (código arancelario agrupado según VARIEDADES), para el Histórico
ruta_variedades_odepa <- function() file.path(RUTAS$raw_odepa_historico, "variedades_odepa.csv")
MESES_NOMBRE   <- c("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
                    "agosto", "septiembre", "octubre", "noviembre", "diciembre")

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
    if (nrow(x) == 0) return(NULL)
    data.frame(mes = as.Date(sprintf("%d-%02d-01", as.integer(x$anio), as.integer(x$mes))),
               especie = x$especie, pais = normalizar_pais(x$pais),
               kilos = as.numeric(x$kilos), fob = as.numeric(x$fob_usd),
               kilos_firme = NA_real_, registros = NA_integer_, archivo = basename(f))
  }))
  if (nrow(d) == 0) return(NULL)
  d[!is.na(d$kilos) & d$kilos > 0 & !is.na(d$fob), ]
}

# Busca el boletín más reciente (este mes o hasta `meses_atras` antes) y devuelve la URL
# de su Excel «Exportaciones». Un boletín que aún no sale redirige a una página de error,
# sin ese enlace.
buscar_boletin_odepa <- function(hoy = Sys.Date(), meses_atras = 3) {
  for (k in 0:meses_atras) {
    m <- lubridate::floor_date(hoy, "month") %m-% months(k)
    pagina <- sprintf(ODEPA_BOLETIN, MESES_NOMBRE[lubridate::month(m)], lubridate::year(m))
    f <- tempfile(fileext = ".html")
    html <- tryCatch({
      descargar_url(pagina, f, timeout = 60)
      paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    }, error = function(e) "")
    unlink(f)
    url <- regmatches(html, regexec('href="([^"]+)"[^>]*>\\s*Exportaciones\\s*</a>', html))[[1]]
    if (length(url) == 2) return(list(url = url[2], boletin = m, pagina = pagina))
  }
  stop("no encontré el Boletín de fruta de ODEPA de los últimos ", meses_atras + 1, " meses")
}

# Lee el Excel «Exportaciones» del boletín (todas las hojas: «2015-2024», «2025-2026»...)
# y lo agrega a especie x país x mes, en el formato de la plantilla.
# Filas del Excel con especie, código, país, mes, kilos y FOB (sin agregar)
leer_filas_boletin_odepa <- function(ruta) {
  hojas <- readxl::excel_sheets(ruta)
  hasta <- suppressWarnings(as.integer(sub(".*?([0-9]{4})\\s*$", "\\1", hojas)))
  if (all(is.na(hasta))) stop("hojas inesperadas en el Excel de ODEPA: ", paste(hojas, collapse = ", "))
  x <- dplyr::bind_rows(lapply(hojas[!is.na(hasta)], function(h) {
    x <- janitor::clean_names(as.data.frame(readxl::read_excel(ruta, sheet = h, col_types = "text")))
    faltan <- setdiff(c("fecha", "pais", "codigo_producto", "volumen_ton", "valor_usd_fob"), names(x))
    if (length(faltan)) stop("a la hoja «", h, "» del Excel de ODEPA le faltan columnas: ",
                             paste(faltan, collapse = ", "))
    x[, c("fecha", "pais", "codigo_producto", "volumen_ton", "valor_usd_fob")]
  }))
  serial <- suppressWarnings(as.numeric(x$fecha))
  x$mes <- if (all(!is.na(serial))) as.Date(serial, origin = "1899-12-30") else as.Date(x$fecha)
  x$mes <- lubridate::floor_date(x$mes, "month")
  x$especie <- asignar_especie(x$codigo_producto)
  x$kilos <- suppressWarnings(as.numeric(x$volumen_ton)) * 1000
  x$fob   <- suppressWarnings(as.numeric(x$valor_usd_fob))
  x <- x[!is.na(x$especie) & !is.na(x$mes) & !is.na(x$kilos) & x$kilos > 0 & !is.na(x$fob), ]
  x$pais <- normalizar_pais(x$pais)
  x
}

# Serie por especie, país y mes (año y mes numéricos). `x`: filas ya leídas, o se leen de `ruta`
leer_excel_boletin_odepa <- function(ruta, x = leer_filas_boletin_odepa(ruta)) {
  x |>
    dplyr::group_by(especie, pais, mes) |>
    dplyr::summarise(kilos = sum(kilos), fob_usd = round(sum(fob), 2), .groups = "drop") |>
    dplyr::transmute(especie, pais, anio = lubridate::year(mes), mes = lubridate::month(mes),
                     kilos = round(kilos, 1), fob_usd) |>
    dplyr::arrange(anio, mes, especie, pais)
}

# Serie por especie, variedad, país y mes (mes como fecha), desde las filas del Excel
variedades_boletin_odepa <- function(x) {
  x$variedad <- asignar_variedad(x$codigo_producto, x$especie)
  x[!x$especie %in% SIN_VARIEDAD, ] |>
    dplyr::group_by(especie, variedad, pais, mes) |>
    dplyr::summarise(kilos = round(sum(kilos), 1), fob_usd = round(sum(fob), 2), .groups = "drop") |>
    dplyr::arrange(mes, especie, variedad, pais) |>
    as.data.frame()
}

# Serie por variedad guardada, por mercado: las variedades con menos de VARIEDAD_MIN del
# volumen de su especie van a «Otras variedades»; `provisorio` marca los últimos
# AJUSTE$meses_provisorio meses del boletín (aún sin IVV). NULL si no hay archivo.
leer_variedades_odepa <- function(ruta = ruta_variedades_odepa(), par = AJUSTE) {
  if (!file.exists(ruta)) return(NULL)
  d <- utils::read.csv(ruta, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  d$mes <- as.Date(d$mes)
  tot <- tapply(d$kilos, d$especie, sum)
  por_var <- d |> dplyr::group_by(especie, variedad) |> dplyr::summarise(k = sum(kilos), .groups = "drop")
  menores <- por_var[por_var$k < VARIEDAD_MIN * tot[por_var$especie], ]
  chica <- paste(d$especie, d$variedad) %in% paste(menores$especie, menores$variedad)
  d$variedad[chica] <- OTRAS_VARIEDADES
  d |>
    dplyr::mutate(mercado = asignar_mercado(pais)) |>
    dplyr::group_by(especie, variedad, mercado, mes) |>
    dplyr::summarise(kilos = sum(kilos), fob = sum(fob_usd), .groups = "drop") |>
    dplyr::mutate(provisorio = mes > max(d$mes) %m-% months(par$meses_provisorio)) |>
    as.data.frame()
}

# Valor final de ODEPA guardado (especie, pais, mes, kilos, fob_usd), o NULL
leer_odepa_historico <- function(ruta = ruta_odepa_historico()) {
  if (!file.exists(ruta)) return(NULL)
  d <- utils::read.csv(ruta, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  d$mes <- as.Date(d$mes)
  d
}

# ¿Cambió la serie lo suficiente para reemplazar la guardada? Hay cambio si aparecen
# meses nuevos o si algún especie-mes (total nacional) de al menos `valor_min` US$
# millones varió más que `tolerancia` (relativo). Así una revisión mínima de ODEPA no
# obliga a reentrenar.
revision_relevante <- function(previo, nuevo, tolerancia = AJUSTE$tolerancia_revision,
                               valor_min = AJUSTE$valor_min_musd) {
  if (is.null(previo) || nrow(previo) == 0) return(TRUE)
  tot <- function(d) d |> dplyr::group_by(especie, mes) |>
    dplyr::summarise(valor_musd = sum(fob_usd) / 1e6, .groups = "drop")
  x <- dplyr::full_join(tot(previo), tot(nuevo), by = c("especie", "mes"), suffix = c("_antes", "_nuevo"))
  if (anyNA(x$valor_musd_antes) || anyNA(x$valor_musd_nuevo)) return(TRUE)
  grandes <- pmax(x$valor_musd_antes, x$valor_musd_nuevo) >= valor_min
  any(abs(x$valor_musd_nuevo[grandes] / x$valor_musd_antes[grandes] - 1) > tolerancia)
}

# Baja el último boletín y deja:
#   - en ruta_odepa_historico(), la serie completa (solo si hubo revisiones relevantes);
#   - en ODEPA_ARCHIVO, los meses posteriores a `ultimo_aduanas` (si no hay ninguno, lo
#     borra; solo lo reescribe si cambia, así actualizar_todo.R no reentrena por nada).
# Si ODEPA no responde, deja los archivos anteriores y sigue.
descargar_odepa <- function(ultimo_aduanas, archivo = file.path(RUTAS$raw_odepa, ODEPA_ARCHIVO),
                            archivo_historico = ruta_odepa_historico()) {
  tryCatch({
    b <- con_reintentos(function() buscar_boletin_odepa())
    xlsx <- tempfile(fileext = ".xlsx")
    on.exit(unlink(xlsx), add = TRUE)
    con_reintentos(function() descargar_url(b$url, xlsx))
    filas <- leer_filas_boletin_odepa(xlsx)
    o <- leer_excel_boletin_odepa(x = filas)
    o_mes <- as.Date(sprintf("%d-%02d-01", o$anio, o$mes))
    etiqueta <- paste0("ODEPA: boletín de ", MESES_NOMBRE[lubridate::month(b$boletin)], " ",
                       lubridate::year(b$boletin), " (datos hasta ", format(max(o_mes), "%Y-%m"), ")")

    # A. Valor final, serie completa
    hist <- data.frame(especie = o$especie, pais = o$pais, mes = o_mes, kilos = o$kilos, fob_usd = o$fob_usd)
    if (revision_relevante(leer_odepa_historico(archivo_historico), hist)) {
      dir.create(dirname(archivo_historico), showWarnings = FALSE, recursive = TRUE)
      utils::write.csv(hist, archivo_historico, row.names = FALSE, fileEncoding = "UTF-8")
      message("ODEPA valor final revisado: serie por país desde ", format(min(o_mes), "%Y-%m"), " hasta ",
              format(max(o_mes), "%Y-%m"), ".")
    } else {
      message("ODEPA valor final: sin revisiones relevantes.")
    }

    # Serie por variedad (Histórico): solo si cambia; no decide el reentrenamiento
    escribir_si_cambia(variedades_boletin_odepa(filas), ruta_variedades_odepa(), "ODEPA por variedad")

    # B. Complemento de los meses que Aduanas aún no publica
    o <- o[o_mes > ultimo_aduanas, ]
    if (nrow(o) == 0) {
      if (file.exists(archivo)) file.remove(archivo)
      message(etiqueta, ": sin meses que Aduanas aún no publique")
      return(invisible(NULL))
    }
    escribir_si_cambia(o, archivo)
    meses <- unique(sprintf("%d-%02d", o$anio, o$mes))
    message(etiqueta, ": ", nrow(o), " filas de ", paste(meses, collapse = ", "),
            ", que Aduanas aún no publica")
    invisible(o)
  }, error = function(e) {
    message("ODEPA no disponible (", conditionMessage(e), "); se deja lo que había en ", archivo,
            ", ", archivo_historico, " y ", ruta_variedades_odepa())
    invisible(NULL)
  })
}

# Escribe `d` como CSV en `archivo` solo si el contenido cambia (así su fecha no cambia
# sin motivo). Con `etiqueta`, lo informa en el registro.
escribir_si_cambia <- function(d, archivo, etiqueta = NULL) {
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  utils::write.csv(d, tmp, row.names = FALSE, fileEncoding = "UTF-8")
  cambia <- !file.exists(archivo) || !identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(archivo)))
  if (cambia) {
    dir.create(dirname(archivo), showWarnings = FALSE, recursive = TRUE)
    file.copy(tmp, archivo, overwrite = TRUE)
  }
  if (!is.null(etiqueta)) message(etiqueta, if (cambia) ": serie guardada (" else ": sin cambios (",
                                  nrow(d), " filas)")
  invisible(cambia)
}

# Premio típico de cada variedad frente a su especie para `mercado` y el mes objetivo `mes`
# (pestaña Estimación, «Referencia por variedad»): mediana del cociente precio de la
# variedad / precio de toda la especie en ese mercado, en el mismo mes del año de los 3
# años previos, solo meses con valor final (no provisorios) y con al menos
# LIMPIEZA$kilos_min_mes de la variedad. Si el mercado no tiene ninguno, el de todos los
# mercados juntos. Devuelve variedad, premio y fuente («este mercado» o «todos los
# mercados»); las variedades sin premio no aparecen.
premio_variedad <- function(var, especie, mercado, mes) {
  vacio <- data.frame(variedad = character(0), premio = numeric(0), fuente = character(0))
  if (is.null(var)) return(vacio)
  mes <- as.Date(mes)
  x <- var[var$especie == especie & !var$provisorio & var$fob > 0 &
             lubridate::month(var$mes) == lubridate::month(mes) &
             var$mes < mes & var$mes >= mes %m-% months(36), ]
  if (nrow(x) == 0) return(vacio)
  cocientes <- function(d) {
    esp <- d |> dplyr::group_by(mes) |> dplyr::summarise(p_esp = sum(fob) / sum(kilos), .groups = "drop")
    d |>
      dplyr::group_by(variedad, mes) |>
      dplyr::summarise(kilos = sum(kilos), fob = sum(fob), .groups = "drop") |>
      dplyr::filter(kilos >= LIMPIEZA$kilos_min_mes) |>
      dplyr::left_join(esp, by = "mes") |>
      dplyr::group_by(variedad) |>
      dplyr::summarise(premio = stats::median((fob / kilos) / p_esp), .groups = "drop")
  }
  en_mercado <- cocientes(x[x$mercado == mercado, ])
  en_todos <- cocientes(x)
  en_todos <- en_todos[!en_todos$variedad %in% en_mercado$variedad, ]
  rbind(data.frame(variedad = en_mercado$variedad, premio = en_mercado$premio, fuente = rep("este mercado", nrow(en_mercado))),
        data.frame(variedad = en_todos$variedad, premio = en_todos$premio, fuente = rep("todos los mercados", nrow(en_todos))))
}
