# Prueba de humo de los módulos del dashboard (sin navegador).
# Uso: Rscript tests/test_app.R  (desde la raíz, con dataset y modelo ya generados)
library(shiny)
source("scripts/_cargar.R")
for (f in list.files("modules", pattern = "\\.R$", full.names = TRUE)) source(f, encoding = "UTF-8")

hist <- readRDS(RUTAS$dataset)
obj  <- readRDS(RUTAS$modelo)
html <- function(x) as.character(x$html)

# Cobertura de los datos: ningún mes faltante en el panel, cada especie con envíos
# todos los años completos (así se detectó que faltaba la mandarina 2015–2016 por el
# cambio de código arancelario) y casi nada en el mercado "Otros"
meses_todos <- seq(min(hist$mes), max(hist$mes), by = "month")
faltan_meses <- meses_todos[!meses_todos %in% hist$mes]
if (length(faltan_meses)) stop("Meses sin datos: ", paste(format(faltan_meses, "%Y-%m"), collapse = ", "))
anios_completos <- seq(lubridate::year(min(hist$mes)), lubridate::year(max(hist$mes)) - 1)
for (e in unique(hist$especie)) {
  a <- unique(lubridate::year(hist$mes[hist$especie == e]))
  if (!all(anios_completos %in% a)) stop(e, " sin datos en ", paste(setdiff(anios_completos, a), collapse = ", "))
}
pct_otros <- sum(hist$kilos[hist$mercado == "Otros"]) / sum(hist$kilos)
stopifnot(pct_otros < 0.005)
cat(sprintf("cobertura ok: %d meses, %d especies, %.2f%% del volumen en «Otros»\n",
            length(meses_todos), length(unique(hist$especie)), 100 * pct_otros))

# Mercados por país (etapa 4): países grandes por separado, Hong Kong con China, cada
# mercado en una región, y el panel usa exactamente los mercados configurados
stopifnot(identical(asignar_mercado(c("HONG KONG", "CHINA", "HOLANDA", "PAISES BAJOS", "COREA DEL SUR", "TAIWAN (FORMOSA",
                                      "MEXICO", "PERU", "RUSIA", "TER.HOLAN.EN AM", "U.S.A.")),
                    c("China", "China", "Países Bajos", "Países Bajos", "Corea del Sur", "Taiwán",
                      "México", "Latinoamérica (otros)", "Europa (otros)", "Latinoamérica (otros)", "Estados Unidos")),
          all(names(REGION_MERCADO) %in% names(MERCADOS)), region_de("Brasil") == "Latinoamérica",
          region_de("Canadá") == "Canadá", all(unique(hist$mercado) %in% names(COLORES_MERCADO)))
# Colores del Histórico según el orden de selección: distintos entre los elegidos
cs <- color_seleccion(c("Brasil", "Países Bajos", "Otros", "Japón"), c("Países Bajos", "Brasil", "Japón"))
stopifnot(identical(cs, c(PALETA[2], PALETA[1], COLOR_OTROS, PALETA[3])))
cat("mercados ok:", length(unique(hist$mercado)), "mercados en el panel\n")

# Países normalizados (Aduanas y ODEPA escriben igual cada país) y texto de vigencia
# cuando el último mes viene solo de ODEPA
stopifnot(identical(normalizar_pais(c("Espa\u00f1a", "ESPANA", "Emiratos \u00c1rabes Unidos", " Canad\u00e1")),
                    c("ESPANA", "ESPANA", "EMIRATOS ARABES UNIDOS", "CANADA")),
          !any(grepl("[^ -~]", unique(leer_cache_aduanas()$pais))))
h_odepa <- rbind(hist[hist$mes == max(hist$mes), ][1, ], hist[hist$mes == max(hist$mes), ][1, ])
h_odepa$mes[2] <- max(hist$mes) %m+% months(1); h_odepa$fuente <- c("Aduanas", "ODEPA")
stopifnot(grepl("y de ODEPA hasta", texto_datos_hasta(h_odepa)),
          !grepl("ODEPA", texto_datos_hasta(h_odepa[1, ])))
cat("países y vigencia ok\n")

# Ajuste con el valor final de ODEPA: valor final = declarado x factor del mercado,
# factor dentro del tope, todas las especies ajustadas, el modelo aprende del valor
# final solo en AJUSTE$entrena_ajustado, y en un mercado-mes grande el factor es el
# cociente entre el FOB de ODEPA y el declarado (con K, casi exacto)
ea <- especie_entrena_ajustado(hist$especie)
stopifnot(all(c("fob_kg_declarado", "fob_declarado", "fob_kg_final", "fob_final", "factor", "factor_nacional",
                "ajuste") %in% names(hist)),
          isTRUE(all.equal(hist$fob_kg_final, hist$fob_kg_declarado * hist$factor)),
          isTRUE(all.equal(hist$fob_kg[ea], hist$fob_kg_final[ea])),
          isTRUE(all.equal(hist$fob_kg[!ea], hist$fob_kg_declarado[!ea])),
          setequal(unique(hist$especie[ea]), c("Kiwi", "Manzana", "Pera", "Palta", "Mandarina", "Durazno y nectarín")),
          all(hist$factor >= AJUSTE$factor_min & hist$factor <= AJUSTE$factor_max),
          all(hist$ajuste %in% c("ODEPA", "Factor típico")),
          all(especie_ajustada(hist$especie)))
ode <- leer_odepa_historico()
stopifnot(!is.null(ode), max(ode$mes) >= max(hist$mes) %m-% months(1))
# Los últimos meses del boletín aún no tienen valor final: factor típico
stopifnot(all(hist$ajuste[hist$mes > max(ode$mes) %m-% months(AJUSTE$meses_provisorio)] == "Factor típico"),
          mean(hist$ajuste[hist$mes <= max(ode$mes) %m-% months(AJUSTE$meses_provisorio)] == "ODEPA") > 0.99)
m <- as.Date("2025-01-01")
cz <- hist[hist$especie == "Cereza" & hist$mercado == "China" & hist$mes == m, ]
o_cz <- sum(ode$fob_usd[ode$especie == "Cereza" & asignar_mercado(ode$pais) == "China" & ode$mes == m])
stopifnot(nrow(cz) == 1, abs(cz$fob_final / o_cz - 1) < 0.001)
# Validación sin información futura: en el origen, los últimos meses usan el factor típico
o <- as.Date("2025-02-01")
sim <- simular_ajuste_en(hist[hist$mes <= o, ], o)
cz2 <- sim[sim$especie == "Cereza" & sim$mercado == "China" & sim$mes == o, ]
real <- hist$factor[hist$especie == "Cereza" & hist$mercado == "China" & hist$mes == o]
stopifnot(nrow(cz2) == 1, cz2$factor != real,
          all(sim$factor[sim$mes <= o %m-% months(AJUSTE$meses_provisorio)] ==
                hist$factor[match(paste(sim$especie, sim$mercado, sim$mes), paste(hist$especie, hist$mercado, hist$mes))][sim$mes <= o %m-% months(AJUSTE$meses_provisorio)]))
cat(sprintf("ajuste ok: cereza a China ene 2025 factor %.3f (ODEPA %.0f, declarado %.0f US$ millones); en la validación desde feb 2025, feb 2025 usa %.3f (real %.3f)\n",
            cz$factor, o_cz / 1e6, cz$fob_declarado / 1e6, cz2$factor, real))

# Con datos de Aduanas, el % a firme siempre se puede calcular y está entre 0 y 1
firme <- hist$pct_firme[grepl("Aduanas", hist$fuente)]
stopifnot(!anyNA(firme), all(firme >= 0 & firme <= 1))

pronosticos <- cargar_pronosticos(obj, hist, horizonte = 15)

# Cada especie de los datos tiene color e ícono propios
stopifnot(all(unique(hist$especie) %in% names(FRUTAS)), nchar(icono_html("Ciruela")) > 0)

# Registra cada actualización por proxy (id del gráfico y series) además de enviarla
llamadas <- list()
.actualizar_series <- actualizar_series
actualizar_series <- function(id, session, series, ...) {
  llamadas[[length(llamadas) + 1]] <<- list(id = id, series = series)
  .actualizar_series(id, session, series, ...)
}
ultima <- function(id, n) {
  l <- Filter(function(x) x$id == id && length(x$series) == n, llamadas)
  if (length(l)) l[[length(l)]]$series else NULL
}
# Los mensajes del proxy se envían como JSON: cada serie debe quedar como arreglo de
# puntos (no como objeto), con null en los meses sin dato
json <- function(x) shiny:::toJSON(x)

# Los gráficos son de highcharter, con el formato de números chileno
stopifnot(inherits(grafico_base(), "highchart"), grafico_base()$x$conf_opts$lang$decimalPoint == ",",
          ms(as.Date("1970-01-02")) == 86400000)

testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  for (esp in c("Cereza", "Uva de mesa", "Manzana")) {
    session$setInputs(especie = esp)
    mercado <- hist |> filter(especie == esp) |> count(mercado, wt = kilos, sort = TRUE) |> pull(mercado)
    # El mes por defecto es el de la tarjeta de la portada (el peak de la temporada)
    mes_def <- mes_destacado(pronosticos[pronosticos$especie == esp & pronosticos$mercado == mercado[1], ])
    session$setInputs(mercado = mercado[1], mes = as.character(mes_def))
    session$elapse(1000)
    stopifnot(!defectos()$sin_estimacion)
    p <- escenario()
    stopifnot(nrow(p) == 1, p$p10 <= p$p50, p$p50 <= p$p90)
    # Sin selector de volumen: el simulador se quitó y se usa siempre el volumen típico
    stopifnot(is.null(input$toneladas), isTRUE(all.equal(parametros()$kilos, defectos()$kilos)))
    # Con el volumen por defecto, el escenario coincide con el pronóstico de ese mes
    fm <- pronosticos[pronosticos$especie == esp & pronosticos$mercado == mercado[1] & pronosticos$mes == p$mes, ]
    if (nrow(fm)) stopifnot(isTRUE(all.equal(p$p50, fm$p50)), isTRUE(all.equal(p$p10, fm$p10)))
    invisible(output$tarjetas); invisible(output$grafico); invisible(output$detalle)
    # Con el gráfico ya dibujado, los observadores lo actualizan por proxy
    session$setInputs(grafico_listo = as.numeric(Sys.time()))
    session$elapse(1000)
    s <- serie()
    stopifnot(nrow(s$h) > 0, all(s$f$especie == esp), all(s$f$mercado == mercado[1]))
    tr <- ultima("grafico", 3)   # observado, banda, mediana
    stopifnot(!is.null(tr), identical(vapply(tr, `[[`, "", "id"), c("obs", "banda", "pron")),
              length(tr[[1]]$data) == nrow(s$h), tr[[1]]$color == color_especie(esp))  # color de la fruta
    es <- ultima("grafico", 2)   # marca del escenario y su rango
    # Con el rango muy incierto no se dibuja la barra (cereza a China, ene 2027: 2,6–10,8)
    stopifnot(!is.null(es), identical(vapply(es, `[[`, "", "id"), c("mes", "rango")),
              if (rango_incierto(p$p10, p$p50, p$p90)) length(es[[2]]$data) == 0 else
                es[[2]]$data[[1]]$low <= es[[1]]$data[[1]]$y && es[[1]]$data[[1]]$y <= es[[2]]$data[[1]]$high)
    # La banda P10–P90 es una serie arearange: puntos {x, low, high}, enviados como arreglo
    stopifnot(length(tr[[2]]$data) > 0, all(c("x", "low", "high") %in% names(tr[[2]]$data[[1]])),
              startsWith(json(tr), '[{"id":"obs","color":'), grepl('"data":[{"x":', json(tr), fixed = TRUE))
    cat(sprintf("%-12s %-15s %s: P50 US$ %.2f (P10 %.2f - P90 %.2f)\n",
                esp, mercado[1], fmt_mes(p$mes), p$p50, p$p10, p$p90))
  }
  # Envíos marginales (cereza a China en noviembre: ~3% del mes peak): sin estimación
  mg <- pronosticos[pronosticos$especie == "Cereza" & pronosticos$mercado == "China" & pronosticos$marginal, ]
  stopifnot(nrow(mg) > 0)
  session$setInputs(especie = "Cereza"); session$setInputs(mercado = "China", mes = as.character(mg$mes[1]))
  session$elapse(1000)
  stopifnot(defectos()$sin_estimacion, grepl("Envíos marginales", as.character(output$aviso$html)))
  # Fuera de temporada (cereza a China en julio): también sin estimación
  session$setInputs(mes = as.character(as.Date("2027-07-01")))
  session$elapse(1000)
  stopifnot(defectos()$sin_estimacion, grepl("sin estimación", as.character(output$aviso$html)))
  cat("meses sin estimación ok:", fmt_mes(mg$mes[1]), "y", fmt_mes(as.Date("2027-07-01")), "\n")
})

# Competencia en la UE (Eurostat): orígenes de fuera de la UE, Chile siempre entre los
# mostrados, Namibia ("NA") leída como país y no como dato faltante
imp <- leer_importaciones_ue()
stopifnot(!is.null(imp), nrow(imp) > 1000, !anyNA(imp$origen), "NA" %in% imp$origen,
          !any(imp$origen %in% EUROSTAT_NO_ORIGEN), setequal(unique(imp$especie), names(EUROSTAT_PRODUCTOS)))
oa <- origenes_principales(imp, "Arándano")
stopifnot("CL" %in% oa, "PE" %in% oa, length(oa) <= 6)
# leer_jsonstat: posición plana con el último dim variando más rápido
js <- list(id = list("a", "b"), size = list(2, 3), value = list("1" = 10, "5" = 20),
           dimension = list(a = list(category = list(index = list(x = 0, y = 1))),
                            b = list(category = list(index = list(p = 0, q = 1, r = 2)))))
lj <- leer_jsonstat(js)
stopifnot(identical(lj$a, c("x", "y")), identical(lj$b, c("q", "r")), identical(lj$valor, c(10, 20)))
# La publicación sube el archivo de Eurostat (la primera vez faltó y la app publicada
# mostraba el panel de competencia sin datos)
stopifnot(any(grepl(ruta_eurostat(), readLines("scripts/publicar_shinyapps.R", encoding = "UTF-8"), fixed = TRUE)))
cat("eurostat ok:", nrow(imp), "filas hasta", fmt_mes(max(imp$mes)), "· arándano:", paste(oa, collapse = " "), "\n")

# Experimentos: cada validación guardada lleva la huella del dataset y del código del
# modelo, para que comparar.R detecte si la referencia quedó desactualizada
tmp <- tempfile(); ruta_bt <- guardar_validacion(data.frame(x = 1), "prueba", carpeta = tmp)
hb <- attr(readRDS(ruta_bt), "huella")
stopifnot(!is.na(hb$dataset), !is.na(hb$codigo), identical(hb[c("dataset", "codigo")], huella_validacion()[c("dataset", "codigo")]))
stopifnot(any(grepl('guardar_validacion(bt, "base")', readLines("scripts/04_entrenar_modelo.R", encoding = "UTF-8"), fixed = TRUE)))
unlink(tmp, recursive = TRUE)
cat("huella de validación ok\n")

testServer(mod_historico_server, args = list(hist = hist, imp = imp), {
  session$setInputs(especie = "Cereza", mercados = c("China", "Estados Unidos"), anios = c(2015, 2030))
  invisible(output$precio); invisible(output$temporada); invisible(output$volumen); invisible(output$tabla)
  session$setInputs(precio_listo = 1, temporada_listo = 1, volumen_listo = 1)
  session$setInputs(anios = c(2020, 2030), mercados = "Países Bajos")
  stopifnot(all(filtrados()$mercado == "Países Bajos"))
  tr <- ultima("precio", length(COLORES_MERCADO))
  stopifnot(identical(vapply(tr, `[[`, logical(1), "visible"), names(COLORES_MERCADO) == "Países Bajos"))
  # El único mercado elegido toma el primer color
  stopifnot(tr[[which(names(COLORES_MERCADO) == "Países Bajos")]]$color == PALETA[1])
  # Meses sin envíos entre temporadas: y = null, para que la línea se corte
  eu <- tr[[which(names(COLORES_MERCADO) == "Países Bajos")]]
  stopifnot(grepl('"y":null', json(eu$data)) || !anyNA(vapply(eu$data, function(p) as.numeric(p$y), 1)))
  stopifnot(!is.null(ultima("temporada", length(COLORES_MERCADO))), !is.null(ultima("volumen", length(COLORES_MERCADO))))
  session$setInputs(mercados = character(0))
  stopifnot(nrow(filtrados()) == 0)
  stopifnot(!any(vapply(ultima("precio", length(COLORES_MERCADO)), `[[`, logical(1), "visible")))
  # Precio declarado: los gráficos usan el FOB de los DUS
  session$setInputs(mercados = "China", tipo_precio = "declarado")
  stopifnot(nrow(filtrados()) > 0, isTRUE(all.equal(filtrados()$fob_kg, filtrados()$fob_kg_declarado)))
  session$setInputs(tipo_precio = "ajustado")
  stopifnot(isTRUE(all.equal(filtrados()$fob_kg, filtrados()$fob_kg_final)),
            !isTRUE(all.equal(filtrados()$fob_kg, filtrados()$fob_kg_declarado)))
  # Competencia: un gráfico de toneladas y uno de precio, con Chile en el color de la marca
  session$setInputs(especie = "Arándano", anios = c(2022, 2030))
  cp <- competencia()
  stopifnot(!is.null(cp), "CL" %in% cp$origen, all(lubridate::year(cp$mes) >= 2022))
  hv <- output$comp_volumen; hp <- output$comp_precio
  stopifnot(grepl("Chile", hv, fixed = TRUE), grepl("Perú", hp, fixed = TRUE), grepl(COLOR_ACENTO, hv, fixed = TRUE))
  session$setInputs(especie = "Cereza")
  stopifnot(grepl("China", as.character(output$nota_competencia$html)))
  cat("histórico ok (proxy en precio, temporada y volumen; competencia en la UE)\n")
})

# Precio por variedad (ODEPA, código arancelario) ------------------------------------
stopifnot(asignar_variedad("08081021", "Manzana") == "Royal Gala",        # orgánica, con su variedad
          asignar_variedad("08052020", "Mandarina") == "Clementina",      # código hasta 2016
          asignar_variedad("08052200", "Mandarina") == "Clementina",
          identical(asignar_variedad(c("08104021", "08104029"), "Arándano"), c("Orgánico", "Convencional")),
          asignar_variedad("08081099", "Manzana") == OTRAS_VARIEDADES,    # «las demás variedades»
          asignar_variedad("0808.30.60", "Pera") == "Coscia")
filas_prueba <- data.frame(especie = c("Pera", "Pera", "Pera", "Cereza"), codigo_producto = c("08083060", "08083070", "08083090", "08092919"),
                           pais = "USA", mes = as.Date("2025-01-01"), kilos = c(500, 1, 500, 10), fob = c(600, 1, 500, 50))
vb <- variedades_boletin_odepa(filas_prueba)
stopifnot(!"Cereza" %in% vb$especie, setequal(vb$variedad, c("Coscia", "D'Anjou", OTRAS_VARIEDADES)))
tmp_var <- tempfile(fileext = ".csv")
stopifnot(escribir_si_cambia(vb, tmp_var), !escribir_si_cambia(vb, tmp_var))  # solo se reescribe si cambia
lv <- leer_variedades_odepa(tmp_var)
stopifnot(!"D'Anjou" %in% lv$variedad, lv$mercado[1] == "Estados Unidos")    # menos de 1%: a «Otras variedades»
stopifnot(is.null(leer_variedades_odepa(tempfile())))
unlink(tmp_var)
var <- leer_variedades_odepa()
stopifnot(!is.null(var), all(c("Royal Gala", "Abate Fetel", "Red Globe", "Nectarín", "Clementina", "Orgánico") %in% var$variedad),
          !any(var$especie %in% SIN_VARIEDAD))
ult_var <- max(var$mes)
stopifnot(all(var$provisorio == (var$mes > ult_var %m-% months(AJUSTE$meses_provisorio))), any(var$provisorio), !all(var$provisorio))
stopifnot(any(grepl("variedades_odepa.csv", readLines("scripts/publicar_shinyapps.R", encoding = "UTF-8"), fixed = TRUE)),
          !any(grepl("variedades_odepa", readLines("scripts/actualizar_todo.R", encoding = "UTF-8"), fixed = TRUE)))  # no entra en la huella

testServer(mod_historico_server, args = list(hist = hist, imp = imp, var = var), {
  session$setInputs(especie = "Pera", mercados = "Estados Unidos", anios = c(2015, 2030), tipo_precio = "ajustado")
  v <- variedades()
  stopifnot(!is.null(v), "Coscia" %in% v$variedad, any(v$provisorio))
  hv <- output$variedad_precio
  stopifnot(grepl("Packham", hv, fixed = TRUE), grepl("provisorio, aún sin IVV", hv, fixed = TRUE))
  tv <- tabla_variedades()
  stopifnot(identical(tv$temporada, sort(tv$temporada, decreasing = TRUE)), any(tv$provisorio))
  # La diferencia es contra el precio de toda la especie en esa temporada
  t1 <- tv[tv$temporada == tv$temporada[1], ]
  esp1 <- sum(t1$fob_kg * t1$toneladas) / sum(t1$toneladas)
  stopifnot(all(abs(t1$diferencia - round(100 * (t1$fob_kg / esp1 - 1))) <= 1))
  invisible(output$variedad_tabla)
  # «Declarado en Aduanas» no cambia el panel por variedad
  session$setInputs(tipo_precio = "declarado")
  stopifnot(identical(variedades(), v))
  session$setInputs(especie = "Uva de mesa", mercados = "Estados Unidos")
  stopifnot(grepl("variedades nuevas", as.character(output$nota_variedad$html)))
  session$setInputs(especie = "Cereza", mercados = "China")
  stopifnot(is.null(variedades()), grepl("no distingue variedades de cereza", as.character(output$nota_variedad$html)))
})
testServer(mod_historico_server, args = list(hist = hist, imp = imp, var = NULL), {
  session$setInputs(especie = "Pera", mercados = "Estados Unidos", anios = c(2015, 2030))
  stopifnot(is.null(variedades()), grepl("Aún no hay datos por variedad", as.character(output$nota_variedad$html)))
  invisible(output$precio)
})
cat("variedades ok:", nrow(var), "filas hasta", fmt_mes(ult_var), "\n")

# Premio típico por variedad (Estimación, «Referencia por variedad») --------------------
fila_var <- function(variedad, mercado, mes, kilos, fob, provisorio = FALSE)
  data.frame(especie = "Manzana", variedad, mercado, mes = as.Date(mes), kilos, fob, provisorio)
# Granny vale 1,10, 1,20 y 1,15 veces la manzana en marzo de los 3 años previos; Gala es el resto
pv <- do.call(rbind, lapply(1:3, function(i) {
  f <- c(1.10, 1.20, 1.15)[i]; m <- sprintf("%d-03-01", 2023 + i)
  rbind(fila_var("Granny Smith", "Estados Unidos", m, 1e5, 1e5 * f), fila_var("Royal Gala", "Estados Unidos", m, 1e5, 1e5 * (2 - f)))
}))
pv <- rbind(pv,
  fila_var("Granny Smith", "Estados Unidos", "2026-02-01", 1e5, 9e5),                     # otro mes: no entra
  fila_var("Fuji", "Estados Unidos", "2026-03-01", 1e4, 1e4),                             # menos de 20 t: no entra (a 1 US$/kg, no mueve la especie)
  fila_var("Fuji", "Estados Unidos", "2025-03-01", 1e5, 1e5, provisorio = TRUE),          # provisorio: no entra
  fila_var("Fuji", "Brasil", "2025-03-01", 1e5, 2e5), fila_var("Royal Gala", "Brasil", "2025-03-01", 1e5, 1e5),
  fila_var("Granny Smith", "Estados Unidos", "2022-03-01", 1e5, 9e5))                     # más de 3 años: no entra
pm <- premio_variedad(pv, "Manzana", "Estados Unidos", "2027-03-01")
g <- pm[pm$variedad == "Granny Smith", ]
stopifnot(nrow(g) == 1, isTRUE(all.equal(g$premio, 1.15)), g$fuente == "este mercado")
# Fuji no tiene marzo válido en Estados Unidos: usa todos los mercados (mar-2025: Fuji 2 US$/kg; manzana 5 / 4 = 1,25)
fj <- pm[pm$variedad == "Fuji", ]
stopifnot(nrow(fj) == 1, fj$fuente == "todos los mercados", isTRUE(all.equal(fj$premio, 2 / 1.25)))
stopifnot(nrow(premio_variedad(pv, "Manzana", "Estados Unidos", "2027-07-01")) == 0, nrow(premio_variedad(NULL, "Manzana", "Estados Unidos", "2027-03-01")) == 0)

testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos, var = var), {
  session$setInputs(especie = "Manzana")
  mm <- hist |> filter(especie == "Manzana") |> count(mercado, wt = kilos, sort = TRUE) |> pull(mercado)
  mes_def <- mes_destacado(pronosticos[pronosticos$especie == "Manzana" & pronosticos$mercado == mm[1], ])
  session$setInputs(mercado = mm[1], mes = as.character(mes_def)); session$elapse(1000)
  r <- referencia_variedades()
  stopifnot(!is.null(r), nrow(r) >= 3, isTRUE(all.equal(r$precio, escenario()$p50 * r$premio)),
            !OTRAS_VARIEDADES %in% r$variedad[-nrow(r)])                                    # «Otras» al final
  ht <- as.character(output$variedades$html)
  stopifnot(grepl("Referencia por variedad", ht), grepl("Royal Gala", ht), grepl("el rango probable es el de la especie", ht, ignore.case = TRUE))
  session$setInputs(especie = "Uva de mesa"); mu <- hist |> filter(especie == "Uva de mesa") |> count(mercado, wt = kilos, sort = TRUE) |> pull(mercado)
  mes_u <- mes_destacado(pronosticos[pronosticos$especie == "Uva de mesa" & pronosticos$mercado == mu[1], ])
  session$setInputs(mercado = mu[1], mes = as.character(mes_u)); session$elapse(1000)
  stopifnot(grepl("variedades nuevas", as.character(output$variedades$html)))
  session$setInputs(especie = "Cereza", mercado = "China"); session$elapse(1000)
  stopifnot(is.null(referencia_variedades()))
})
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  session$setInputs(especie = "Manzana", mercado = "Estados Unidos"); session$elapse(1000)
  stopifnot(is.null(referencia_variedades()))
})
cat("referencia por variedad ok\n")

# Precio por caja: formato típico por especie, editable en Estimación
stopifnot(identical(caja_kg("Cereza"), 5), all(names(CAJA_KG) %in% ESPECIES$especie), nrow(ESPECIES) == length(CAJA_KG),
          identical(fmt_kg(8.2), "8,2"), identical(fmt_kg(5), "5"),
          !caja_valida(NA), !caja_valida(NULL), !caja_valida(0), caja_valida(2.5))
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  session$setInputs(especie = "Cereza")
  mes_c <- mes_destacado(pronosticos[pronosticos$especie == "Cereza" & pronosticos$mercado == "China", ])
  session$setInputs(mercado = "China", mes = as.character(mes_c), caja = 5); session$elapse(1000)
  p <- escenario(); ht <- as.character(output$tarjetas$html)
  stopifnot(grepl(paste0("US$ ", fmt_num(p$p50 * 5), " por caja de 5 kg"), ht, fixed = TRUE))
  if (!rango_incierto(p$p10, p$p50, p$p90))
    stopifnot(grepl(paste0("US$ ", fmt_num(p$p10 * 5), "–", fmt_num(p$p90 * 5), " por caja"), ht, fixed = TRUE))
  session$setInputs(caja = 2.5)
  stopifnot(grepl(paste0("US$ ", fmt_num(p$p50 * 2.5), " por caja de 2,5 kg"), as.character(output$tarjetas$html), fixed = TRUE))
  session$setInputs(caja = NA)
  stopifnot(!grepl("por caja", as.character(output$tarjetas$html)))
})
ui_ini <- as.character(mod_inicio_ui("inicio", hist, obj, pronosticos))
stopifnot(grepl("por caja de 5 kg", ui_ini, fixed = TRUE))
cat("precio por caja ok\n")

# Lo que estimamos vs lo que pasó: historial de la validación realista, calibrado sin mirar el futuro
hv <- obj$validacion$historial
stopifnot(!is.null(hv), nrow(hv) > 1000, !anyDuplicated(hv[, c("especie", "mercado", "mes")]),
          all(hv$p10 <= hv$p50 & hv$p50 <= hv$p90), all(hv$origen < hv$mes))
bt_s <- data.frame(especie = "A", mercado = "M", mes = rep(seq(as.Date("2020-01-01"), by = "month", length.out = 24), each = 1),
                   p10 = 0.9, p50 = 1, p90 = 1.1, fob_kg = 1, kilos = 1, ingenuo_12 = 1, ingenuo_ultimo = 1)
bt_s$origen <- bt_s$mes %m-% months(2); bt_s$h <- 2
bt_s$fob_kg[bt_s$mes >= as.Date("2021-06-01")] <- 5   # un salto posterior no debe ensanchar los rangos de antes
hs <- historial_estimaciones(bt_s, min_origenes = 3)
stopifnot(nrow(hs) > 0, all(hs$p90[hs$origen <= as.Date("2021-03-01")] < 2))
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  session$setInputs(especie = "Cereza", mercado = "China", mes = as.character(mes_destacado(
    pronosticos[pronosticos$especie == "Cereza" & pronosticos$mercado == "China", ]))); session$elapse(1000)
  x <- historial_combo()
  stopifnot(nrow(x) >= 4, "2026-01-01" %in% as.character(x$mes))
  ht <- as.character(output$historial$html)
  stopifnot(grepl("Lo que estimamos vs lo que pasó", ht), grepl("cayó dentro del rango en", ht),
            grepl("no publicadas", ht), !grepl("pocas para juzgar", ht))
  invisible(output$historial_grafico)
})
obj_sin <- obj; obj_sin$validacion$historial <- NULL
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj_sin, pronosticos = pronosticos), {
  session$setInputs(especie = "Cereza", mercado = "China"); session$elapse(1000)
  stopifnot(is.null(output$historial$html) || !nzchar(as.character(output$historial$html)))
})
cat("estimado vs real ok\n")

# Sesgo del valor central por especie (historial de estimaciones)
hs_s <- data.frame(especie = rep(c("A", "B", "C"), each = 6), fob_kg = 1,
                   p50 = c(0.85, 0.88, 0.9, 0.86, 1.05, 0.8,   1.1, 1.2, 0.95, 1.15, 1.1, 1.3,   0.98, 1.02, 0.99, 1.01, 0.97, 1.03))
ss <- sesgo_especie(hs_s)
stopifnot(identical(ss$lado, c("bajo", "sobre", NA)), is.null(sesgo_especie(NULL)))
sg <- sesgo_especie(hv)
stopifnot(all(c("Uva de mesa", "Ciruela") %in% sg$especie[sg$lado %in% "bajo"]),
          !any(c("Manzana", "Pera") %in% sg$especie[!is.na(sg$lado)]))
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  session$setInputs(especie = "Uva de mesa"); mu <- mercados_de[["Uva de mesa"]]
  session$setInputs(mercado = mu[1], mes = as.character(mes_destacado(pronostico_de("Uva de mesa", mu[1])))); session$elapse(1000)
  stopifnot(grepl("<b>bajo el valor final</b>\\s+7 de cada 10 veces \\(mediana 11%\\)", as.character(output$aviso$html)))
  session$setInputs(especie = "Manzana"); mm <- mercados_de[["Manzana"]]
  session$setInputs(mercado = mm[1], mes = as.character(mes_destacado(pronostico_de("Manzana", mm[1])))); session$elapse(1000)
  stopifnot(!grepl("el valor final</b>", as.character(output$aviso$html), fixed = TRUE))
})
testServer(mod_modelo_server, args = list(obj = obj), {
  stopifnot(grepl("suele quedar bajo", output$por_especie), grepl("Valor central frente al valor final", output$por_especie))
})
testServer(mod_modelo_server, args = list(obj = obj_sin), {
  stopifnot(!grepl("Valor central frente al valor final", output$por_especie))
})
cat("sesgo por especie ok\n")

# Ajustes de lectura: avisos cortos, asterisco en la referencia por variedad, portada sin «nuestros»
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos, var = var), {
  session$setInputs(especie = "Uva de mesa"); mu <- mercados_de[["Uva de mesa"]]
  session$setInputs(mercado = mu[1], mes = as.character(mes_destacado(pronostico_de("Uva de mesa", mu[1])))); session$elapse(1000)
  av <- gsub("<[^>]+>", " ", as.character(output$aviso$html))
  palabras <- lengths(strsplit(trimws(gsub("\\s+", " ", av)), " "))
  stopifnot(palabras < 90, !grepl("nadie la anticipa", av))
  r <- referencia_variedades(); ht <- as.character(output$variedades$html)
  stopifnot(!grepl("<th>Premio de</th>", ht, fixed = TRUE),
            sum(gregexpr('class="marca-nota"', ht, fixed = TRUE)[[1]] > 0) == sum(r$fuente == "todos los mercados"))
})
ui_ini <- as.character(mod_inicio_ui("inicio", hist, obj, pronosticos))
stopifnot(!grepl("nuestros", ui_ini, ignore.case = TRUE), grepl("Para productores y exportadores", ui_ini))
cat("ajustes de lectura ok\n")

# Calculadora de retorno (opcional): ejemplo de la spec y casos sin datos
rr <- retorno_productor(4.5, 5, 0.08, list(2, 1.5, 0.5, NA), 0.8, 900)
stopifnot(isTRUE(all.equal(rr$caja, 16.7)), isTRUE(all.equal(rr$kg_exportado, 3.34)),
          isTRUE(all.equal(rr$kg_entregado, 2.672)), isTRUE(all.equal(rr$clp_kg_exportado, 3006)),
          is.null(retorno_productor(4.5, 5, NA, list(NA, NA))),         # sin costos: sin retorno
          is.na(retorno_productor(4.5, 5, 0.08)$kg_entregado),            # sin % exportable
          is.null(retorno_productor(NA, 5, 0.08)), is.null(retorno_productor(4.5, NA, 0.08)))
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  session$setInputs(especie = "Cereza")
  session$setInputs(mercado = "China", mes = as.character(mes_destacado(pronostico_de("Cereza", "China"))), caja = 5); session$elapse(1000)
  stopifnot(grepl("Ingresa la comisión o los costos", as.character(output$retorno$html)))
  session$setInputs(ret_comision = 8, ret_materiales = 2, ret_packing = 1.5, ret_flete = 0.5)
  p <- escenario(); ht <- as.character(output$retorno$html)
  esperado <- retorno_productor(p$p50, 5, 0.08, list(2, 1.5, 0.5))
  stopifnot(grepl(paste0("US$ ", fmt_num(esperado$caja)), ht, fixed = TRUE), grepl("valor central estimado de", ht),
            !grepl("kilo entregado al packing", ht), grepl("no la reemplaza", ht))
  session$setInputs(ret_fob = 4.5, ret_exportable = 80)
  ht <- as.character(output$retorno$html)
  stopifnot(grepl("US$ 16,70", ht, fixed = TRUE), grepl("US$ 3,34", ht, fixed = TRUE), grepl("US$ 2,67", ht, fixed = TRUE),
            grepl("el que escribiste", ht))
})
cat("retorno al productor ok\n")

# Avance de la temporada: datos sintéticos (cereza parte en septiembre; la cola de agosto
# es de la temporada anterior) y el panel con los datos reales
sint <- data.frame(especie = "Cereza",
  mercado = c("China", "China", "China", "China", "China", "Estados Unidos", "Estados Unidos"),
  mes = as.Date(c("2025-09-01", "2025-11-01", "2026-01-01", "2026-08-01", "2026-11-01", "2025-11-01", "2026-11-01")),
  kilos = c(100, 1000, 9000, 500, 1200, 40, 30) * 1000,
  fuente = c(rep("Aduanas", 4), "ODEPA", "Aduanas", "ODEPA"))
av <- avance_temporada(sint, "Cereza", "Estados Unidos")
tv <- av$tabla
stopifnot(av$temporada == "2026-27", av$desde == as.Date("2026-09-01"), identical(av$odepa, as.Date("2026-11-01")),
          identical(tv$mercado, c("China", "Estados Unidos", "Total")),
          tv$actual == c(1200, 30, 1230) * 1000, tv$anterior == c(1100, 40, 1140) * 1000,
          isTRUE(all.equal(tv$variacion[1], 1200 / 1100 - 1)), is.na(tv$variacion[2]),   # < AVANCE_MIN_T t
          isTRUE(all.equal(av$avance_anterior, 1140 / 10640)),  # la cola de agosto es de la anterior
          nombre_temporada(inicio_temporada("Manzana", as.Date("2026-11-01"))) == "2026",
          is.null(avance_temporada(sint, "Cereza", ultimo = as.Date("2027-10-01"))))
testServer(mod_prediccion_server, args = list(hist = hist, obj = obj, pronosticos = pronosticos), {
  session$setInputs(especie = "Cereza"); session$setInputs(mercado = "China"); session$elapse(1000)
  ht <- as.character(output$avance$html)
  stopifnot(grepl("Avance de la temporada", ht), grepl("no una señal de precio", ht), grepl('class="fila-sel"', ht),
            grepl("misma fecha de la temporada anterior", ht))
})
cat("avance de temporada ok\n")

# Aduanas bloqueada (desafío anti-bots de datos.gob.cl: 202 sin contenido y x-amzn-waf-action)
f_vacio <- tempfile(); file.create(f_vacio); f_lleno <- tempfile(); writeLines("x", f_lleno)
err_bloqueo <- tryCatch(revisar_descarga(list(`x-amzn-waf-action` = "challenge"), f_vacio, 202, "u"), error = conditionMessage)
err_vacio <- tryCatch(revisar_descarga(list(), f_vacio, 200, "u"), error = conditionMessage)
stopifnot(identical(err_bloqueo, MENSAJE_BLOQUEO), grepl("^el archivo llegó vacío", err_vacio),
          isTRUE(revisar_descarga(list(), f_lleno, 200, "u")))
unlink(c(f_vacio, f_lleno))
# Un mes cargado a mano (con otro nombre de archivo) cuenta como guardado y no se vuelve a bajar
tmp_adu <- tempfile(); dir.create(tmp_adu)
utils::write.csv(data.frame(mes = "2026-11-01", especie = "Cereza", pais = "CHINA", kilos_firme = 0, kilos = 1, fob = 1,
                            registros = 1, archivo = "exportaciones-noviembre-2026.rar"),
                 file.path(tmp_adu, "exportaciones-noviembre-2026.csv"), row.names = FALSE, fileEncoding = "UTF-8")
stopifnot(identical(meses_aduanas_guardados(tmp_adu), "2026-11"), "2026-10" %in% meses_aduanas_guardados())
unlink(tmp_adu, recursive = TRUE)
la <- readLines("scripts/actualizar_todo.R", encoding = "UTF-8")
stopifnot(any(grepl("Aduanas no disponible", la[grepl("^MENSAJES_AL_REGISTRO", la)], fixed = TRUE)))
fa <- readLines("R/fuente_aduanas.R", encoding = "UTF-8")
stopifnot(any(grepl('message("Aduanas no disponible: "', fa, fixed = TRUE)))
cat("aduanas bloqueada ok\n")

testServer(mod_modelo_server, args = list(obj = obj), {
  invisible(output$resumen); invisible(output$por_plazo); invisible(output$dispersion)
  invisible(output$importancia); invisible(output$por_especie)
  cat("modelo ok\n")
})

# El precio de referencia salta los envíos marginales: para cereza a China en nov 2026
# no debe ser abril 2026 (94 t) sino el cierre de la temporada anterior
mes_nov <- max(hist$mes) %m+% months(1)
esc <- armar_escenario(hist, "Cereza", "China", mes_nov, kilos = 1e7, tc = 900)
h_cc <- hist[hist$especie == "Cereza" & hist$mercado == "China" & hist$mes < mes_nov, ]
ref <- h_cc[h_cc$mes == mes_nov %m-% months(esc$meses_desde_ultimo), ]
stopifnot(nrow(ref) == 1, ref$fob_kg == esc$precio_ultimo,
          ref$kilos >= LIMPIEZA$frac_relevante * max(h_cc$kilos[h_cc$mes > ref$mes %m-% months(12)]))
stopifnot(identical(obj$frac_relevante, LIMPIEZA$frac_relevante))  # modelo entrenado con el umbral vigente
cat("precio de referencia ok:", fmt_mes(ref$mes), fmt_num(ref$fob_kg), "
")

# "En temporada" ignora envíos marginales: cereza a China en enero sí, en abril no
stopifnot(valores_defecto(hist, "Cereza", "China", as.Date("2027-01-01"))$en_temporada,
          !valores_defecto(hist, "Cereza", "China", as.Date("2027-04-01"))$en_temporada)

f <- pronosticar_temporada(obj, hist, "Cereza", "China", horizonte = 15)
print(f[, c("mes", "precio_ultimo", "precio_hace_12", "kilos", "p10", "p50", "p90")])
# El pronóstico precalculado es igual al calculado solo para esa combinación
g <- pronosticos[pronosticos$especie == "Cereza" & pronosticos$mercado == "China", ]
stopifnot(identical(f$mes, g$mes), isTRUE(all.equal(f$p50, g$p50)), isTRUE(all.equal(f$p10, g$p10)),
          isTRUE(all.equal(f$p90, g$p90)))
cat("pronósticos precalculados ok:", nrow(pronosticos), "filas
")

# Validación realista guardada con el modelo, y rangos calibrados (nunca más angostos)
stopifnot(!is.null(obj$validacion), !is.null(obj$calibracion), obj$validacion$n > 1000,
          obj$validacion$cobertura_calibrada > 70)
esc0 <- armar_escenario(hist, "Cereza", "China", max(hist$mes) %m+% months(2), kilos = 1e8, tc = 900)
sin_cal <- predecir_escenario(modifyList(obj, list(calibracion = NULL)), esc0)
con_cal <- predecir_escenario(obj, esc0)
stopifnot(con_cal$p50 == sin_cal$p50, con_cal$p10 <= sin_cal$p10, con_cal$p90 >= sin_cal$p90)
# Ancho mínimo del rango antes de calibrar (RANGO_PISO): el modelo lo guarda, y un lado casi
# nulo se ensancha desde ese mínimo sin mover la mediana
stopifnot(identical(obj$calibracion$piso, RANGO_PISO), RANGO_PISO == 0.20)
casi_nulo <- aplicar_factores(data.frame(especie = "X", mercado = "Y", p10 = 0.999, p50 = 1, p90 = 1.3),
                              list(piso = RANGO_PISO, global = c(s_bajo = 1, s_alto = 1),
                                   especie = data.frame(especie = character(0), s_bajo = numeric(0), s_alto = numeric(0)),
                                   combo = data.frame(especie = character(0), mercado = character(0), s_bajo = numeric(0), s_alto = numeric(0))))
stopifnot(isTRUE(all.equal(casi_nulo$p10, 0.80)), isTRUE(all.equal(casi_nulo$p90, 1.3)), casi_nulo$p50 == 1)
cat(sprintf("calibración ok: cereza China P10-P90 %.2f-%.2f -> %.2f-%.2f; error típico ±%.0f%%
",
            sin_cal$p10, sin_cal$p90, con_cal$p10, con_cal$p90, error_tipico(obj$validacion, "Cereza", "China")))

# Portada: una tarjeta por especie, en su mercado principal, con mini-gráfico
pan <- panorama_frutas(hist, pronosticos)
stopifnot(setequal(pan$especie, unique(hist$especie)), !anyNA(pan$mercado), !any(es_grupo(pan$mercado)))
stopifnot(identical(ordenar_mercados(c("Europa (otros)" = 9, "Brasil" = 5, "Otros" = 7, "Japón" = 6)),
                    c("Japón", "Brasil", "Europa (otros)", "Otros")))
ok_p <- !is.na(pan$p50)
stopifnot(all(pan$p10[ok_p] <= pan$p50[ok_p] & pan$p50[ok_p] <= pan$p90[ok_p]))
r <- pan[1, ]
sv <- as.character(sparkline_svg(hist[hist$especie == r$especie & hist$mercado == r$mercado, ],
                                 pronosticos[pronosticos$especie == r$especie & pronosticos$mercado == r$mercado, ],
                                 color_especie(r$especie), r$mes))
stopifnot(grepl("^<svg", sv), grepl("polyline", sv))
invisible(mod_inicio_ui("inicio", hist, obj, pronosticos))
testServer(mod_inicio_server, {
  session$setInputs(ir = "Cereza")   # navegar a Estimación no debe fallar
})
# Etapa 3: la tarjeta muestra el mes peak de la temporada en curso o la siguiente, nunca
# un mes que ya pasó ni uno de envíos marginales, y ningún rango visible es absurdo
hoy <- lubridate::floor_date(Sys.Date(), "month")
stopifnot(all(pan$mes[ok_p] >= hoy), all(pan$mes[ok_p] > max(hist$mes)))
clave <- function(d) paste(d$especie, d$mercado, d$mes)
fp <- pronosticos[match(clave(pan[ok_p, ]), clave(pronosticos)), ]
stopifnot(!any(fp$marginal), all(fp$pct_peak >= VISIBLE$frac_destacado | fp$pct_peak == max(fp$pct_peak)))
vis <- pan[ok_p & !pan$incierto, ]
stopifnot(all(vis$p10 >= VISIBLE$p10_min * vis$p50), all(vis$p90 <= VISIBLE$ratio_max * vis$p10))
stopifnot(pan$mes[pan$especie == "Cereza"] == as.Date(paste0(lubridate::year(hoy) + (lubridate::month(hoy) > 1), "-01-01")))
# Marcas de visibilidad: marginal por volumen, incierto por el ancho del rango
stopifnot(all(c("pct_peak", "marginal", "incierto") %in% names(pronosticos)),
          identical(pronosticos$marginal, pronosticos$pct_peak < VISIBLE$frac_peak),
          !any(pronosticos$incierto & pronosticos$p90 <= VISIBLE$ratio_max * pronosticos$p10 &
                 pronosticos$p10 >= VISIBLE$p10_min * pronosticos$p50))
# Temporada en curso con solo la cola (menos de frac_destacado): se pasa a la siguiente
ff <- data.frame(mes = seq(as.Date("2030-01-01"), by = "month", length.out = 9),
                 kilos = c(10, 8, 0, 0, 50, 100, 60, 0, 0))
ff$pct_peak <- ff$kilos / 100; ff$marginal <- ff$pct_peak < VISIBLE$frac_peak
stopifnot(mes_destacado(ff, desde = as.Date("2030-01-01")) == as.Date("2030-06-01"),
          mes_destacado(ff, desde = as.Date("2030-07-01")) == as.Date("2030-07-01"),
          is.na(mes_destacado(ff, desde = as.Date("2030-08-01"))))
print(pan[, c("especie", "mercado", "mes", "p10", "p50", "p90", "anterior", "variacion")], row.names = FALSE, digits = 3)
cat("inicio ok
")

# La UI completa se construye sin errores
source("app.R", local = new.env())
cat("app.R ok\n")

# Mezcla con el precio del año anterior: desde MEZCLA$desde_meses después del último
# dato, la mediana es el promedio del modelo y el precio observado del año anterior
p12_tab <- precios_anio_anterior(hist)
mz <- pronosticos[pronosticos$mezcla, ]
stopifnot(nrow(mz) > 0, all(meses_entre(max(hist$mes), mz$mes) >= MEZCLA$desde_meses),
          !any(pronosticos$mezcla[meses_entre(max(hist$mes), pronosticos$mes) < MEZCLA$desde_meses]))
ref <- p12_tab$p12[match(paste(mz$especie, mz$mercado, mz$mes), paste(p12_tab$especie, p12_tab$mercado, p12_tab$mes))]
stopifnot(isTRUE(all.equal(mz$p50, (mz$p50_modelo + ref) / 2)), all(mz$p10 <= mz$p50 & mz$p50 <= mz$p90))
# Valor central suavizado (promedio de los cuantiles 40-60): casi nunca copia el precio
# del mismo mes del año anterior (con la mediana sola pasaba en ~5% de los pronósticos)
p12v <- precios_anio_anterior(hist)
iv <- match(paste(pronosticos$especie, pronosticos$mercado, pronosticos$mes), paste(p12v$especie, p12v$mercado, p12v$mes))
igual <- mean(abs(pronosticos$p50 - p12v$p12[iv]) < 1e-9, na.rm = TRUE)
stopifnot(identical(CUANTILES, c(0.1, 0.4, 0.5, 0.6, 0.9)), igual < 0.02)
cat(sprintf("valor central ok: %.1f%% de los pronósticos igual al año anterior\n", 100 * igual))
cat("mezcla ok:", nrow(mz), "de", nrow(pronosticos), "pronósticos mezclados con el año anterior
")

# app.R: estado compartido que se recarga solo si cambian los archivos, y aviso de
# datos desactualizados
app_env <- new.env()
suppressMessages(sys.source("app.R", envir = app_env, keep.source = FALSE))
e1 <- app_env$cargar_estado(); e2 <- app_env$cargar_estado()
stopifnot(!is.null(e1), identical(e1, e2), nrow(e1$hist) == nrow(hist))
stopifnot(inherits(app_env$ui(NULL), c("shiny.tag", "shiny.tag.list", "list")))
stopifnot(is.null(app_env$aviso_desactualizado(hist)) ||
            max(hist$mes) < floor_date(Sys.Date(), "month") %m-% months(4))
viejo <- hist; viejo$mes <- viejo$mes %m-% months(12)
stopifnot(grepl("Datos desactualizados", as.character(app_env$aviso_desactualizado(viejo))))
app_env$estado_app$fechas <- "otra"          # simula archivos nuevos: debe recargar
e3 <- app_env$cargar_estado()
stopifnot(!identical(app_env$estado_app$fechas, "otra"), nrow(e3$hist) == nrow(hist))
# Textos honestos: la app dice que el FOB es el declarado, marca las especies en
# consignación y no promete lo que no hace
ui_html <- as.character(app_env$ui(NULL))
for (frase in c("FOB declarado", "es una marca de demostración", "Referencia para conversar tu liquidación",
                "El FOB no es el retorno al productor", "unos 2 meses de atraso",
                "FOB ajustado · valor final ODEPA", "Valor central declarado · rango según valor final",
                "valor final de cada mercado", "Límites del ajuste")) {
  if (!grepl(frase, ui_html, fixed = TRUE)) stop("Falta en la UI: «", frase, "»")
}
for (frase in c("lo que realmente ocurrió", "Tu liquidación frente al mercado", "Datos al día", "P10–P90")) {
  if (grepl(frase, ui_html, fixed = TRUE)) stop("La UI todavía dice: «", frase, "»")
}
firme <- pct_firme_reciente(hist)
stopifnot(en_consignacion("Cereza", firme), !en_consignacion("Manzana", firme),
          identical(en_consignacion("No existe", firme), FALSE))
cat("textos ok (FOB declarado, consignación:",
    paste(names(firme)[en_consignacion(names(firme), firme)], collapse = ", "), ")\n")

cat("app ok (recarga de datos y aviso de desactualizados)
")
