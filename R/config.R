# Configuración central del proyecto ------------------------------------------
# Shiny carga automáticamente todos los archivos de R/ al iniciar la app.
# Los scripts de scripts/ los cargan con source() (ver scripts/_cargar.R).

`%m+%` <- lubridate::`%m+%`
`%m-%` <- lubridate::`%m-%`

RUTAS <- list(
  raw_aduanas  = "data/raw/aduanas",
  raw_odepa    = "data/raw/odepa",
  raw_odepa_historico = "data/raw/odepa_historico",
  raw_bcch     = "data/raw/bcch",
  aduanas_mes  = "data/processed/aduanas_mensual",
  tipo_cambio  = "data/processed/tipo_cambio_mensual.csv",
  dataset      = "data/processed/dataset.rds",
  modelo       = "models/modelo.rds",
  pronosticos  = "models/pronosticos.rds"
)

# Especies -------------------------------------------------------------------
# patron_sa: expresión regular sobre el código arancelario (8 dígitos, Sistema
#            Armonizado chileno). 0806.20 son pasas, por eso uva usa 080610.
#            Mandarina: hasta 2016 el código era 0805.20; desde la enmienda 2017 del
#            Sistema Armonizado se divide en 0805.21 / 0805.22 / 0805.29.
ESPECIES <- data.frame(
  especie    = c("Cereza", "Uva de mesa", "Arándano", "Manzana", "Pera",
                 "Kiwi", "Ciruela", "Durazno y nectarín", "Palta",
                 "Mandarina", "Limón"),
  patron_sa  = c("^080929", "^080610", "^081040", "^080810", "^080830",
                 "^081050", "^080940", "^080930", "^080440",
                 "^0805(20|21|22|29)", "^080550"),
  stringsAsFactors = FALSE
)

# Variedades según el código arancelario (8 dígitos) -----------------------------------
# Para el panel «Precio por variedad» del Histórico (datos del boletín de ODEPA). En manzana,
# pera y uva el código distingue variedades (la orgánica va con su variedad); durazno y
# nectarín, y mandarina y clementina, van por separado (también con los códigos 0805.20.xx
# hasta 2016); en arándano y kiwi solo orgánico o convencional. Cereza, ciruela, limón y
# palta no tienen apertura útil (cereza: 99% en un solo código; palta: 99% Hass).
# Los códigos sin fila y «las demás variedades» van a «Otras variedades».
VARIEDADES <- data.frame(
  patron = c(
    "^0808101", "^080810(21|29)", "^0808103", "^080810(41|49)", "^080810(51|59)",
    "^080810(61|69)", "^0808107",
    "^0808301", "^0808302", "^0808303", "^0808304", "^0808305", "^0808306", "^0808307",
    "^080610(11|19)", "^080610(21|29)", "^080610(31|39)", "^0806104", "^080610(51|59)",
    "^080610(61|69)", "^0806107", "^0806108",
    "^0809301", "^0809302",
    "^0805(2010|2100)", "^0805(2020|2200)",
    "^081040[0-9]1$", "^081040[0-9][02-9]$",
    "^0810501", "^0810509"),
  especie = c(rep("Manzana", 7), rep("Pera", 7), rep("Uva de mesa", 8),
              rep("Durazno y nectarín", 2), rep("Mandarina", 2), rep("Arándano", 2), rep("Kiwi", 2)),
  variedad = c(
    "Richared Delicious", "Royal Gala", "Red Starking", "Fuji", "Braeburn", "Granny Smith", "Red Chief",
    "Packham's Triumph", "Asiáticas", "Abate Fetel", "Bartlett", "Beurre Bosc", "Coscia", "D'Anjou",
    "Thompson Seedless", "Flame Seedless", "Red Globe", "Ribier", "Crimson Seedless",
    "Black Seedless", "Sugraone", "Ruby Seedless",
    "Nectarín", "Durazno",
    "Mandarina", "Clementina",
    "Orgánico", "Convencional",
    "Orgánico", "Convencional"),
  stringsAsFactors = FALSE
)
OTRAS_VARIEDADES <- "Otras variedades"
# Variedades con menos de esta fracción del volumen de su especie van a «Otras variedades»
VARIEDAD_MIN <- 0.01
# Especies cuyo código no distingue variedades (el panel lo dice)
SIN_VARIEDAD <- c("Cereza", "Ciruela", "Limón", "Palta")

# Caja típica de exportación (kilos netos) ----------------------------------------------
# Para mostrar el equivalente por caja del precio por kilo. Los DUS no traen las cajas por
# ítem (los bultos van en un anexo aparte, por declaración completa), así que no se mide:
# es el formato más común de cada especie y en Estimación el usuario puede cambiarlo.
CAJA_KG <- c("Cereza" = 5, "Uva de mesa" = 8.2, "Arándano" = 1.5, "Manzana" = 18,
             "Pera" = 18, "Kiwi" = 10, "Ciruela" = 5, "Durazno y nectarín" = 9,
             "Palta" = 10, "Mandarina" = 10, "Limón" = 17)
caja_kg <- function(especie) unname(CAJA_KG[especie])
fmt_kg <- function(x) trimws(format(x, decimal.mark = ",", big.mark = "."))
# ¿El peso de caja sirve para calcular? (vacío, cero o negativo: no se muestra el equivalente)
caja_valida <- function(kg) length(kg) == 1 && !is.na(kg) && is.numeric(kg) && kg > 0

# Mes en que empieza la temporada de exportación de cada especie (para el avance de la
# temporada): uno de los de menor volumen del año (datos 2019–2025), para no mezclar la cola
# de una temporada con el inicio de la siguiente. Las de verano empiezan en septiembre (en
# julio-agosto aún sale uva y cereza de la anterior), la palta en julio y las de
# otoño-invierno en enero.
INICIO_TEMPORADA <- c("Cereza" = 9, "Uva de mesa" = 9, "Arándano" = 9, "Ciruela" = 9,
                      "Durazno y nectarín" = 9, "Palta" = 7, "Manzana" = 1, "Pera" = 1,
                      "Kiwi" = 1, "Mandarina" = 1, "Limón" = 1)
# Bajo este volumen (t) a la misma fecha de la temporada anterior no se muestra la variación
AVANCE_MIN_T <- 50

# Variedad de cada código (ya asignado a `especie`); «Otras variedades» si no tiene fila
asignar_variedad <- function(codigo_arancel, especie) {
  codigo <- gsub("\\D", "", codigo_arancel)
  out <- rep(NA_character_, length(codigo))
  for (i in seq_len(nrow(VARIEDADES))) {
    hit <- is.na(out) & especie %in% VARIEDADES$especie[i] & grepl(VARIEDADES$patron[i], codigo)
    out[hit] <- VARIEDADES$variedad[i]
  }
  out[is.na(out)] <- OTRAS_VARIEDADES
  out
}

asignar_especie <- function(codigo_arancel) {
  out <- rep(NA_character_, length(codigo_arancel))
  for (i in seq_len(nrow(ESPECIES))) {
    out[is.na(out) & grepl(ESPECIES$patron_sa[i], codigo_arancel)] <- ESPECIES$especie[i]
  }
  out
}

# Mercados -------------------------------------------------------------------
# Agrupa el país de destino (glosa de Aduanas, en mayúsculas y sin tildes) en
# mercados. Lo que no calce queda en "Otros". scripts/02 informa qué países
# quedaron en "Otros" para que puedas ajustar esta lista.
MERCADOS <- c(
  "Estados Unidos" = "^U\\.?S\\.?A|ESTADOS UNIDOS|PUERTO RICO",
  # Hong Kong va con China: recibe menos de 1% de lo que va a China (cereza: <1.000 t
  # por temporada desde 2018-19) y a un precio parecido; solo no tendría meses útiles.
  "China"          = "^CHINA|HONG KONG",
  # Países grandes de cada región (5% o más del volumen de su región en 2023–2026),
  # cada uno con su mercado; el resto de la región queda en «(otros)».
  # Algunas glosas vienen truncadas («PAISES BAJO», «TERRITORIOS FRANCESE»)
  "Países Bajos"   = "PAISES BAJO|HOLANDA",
  "Reino Unido"    = "REINO UNIDO",
  "España"         = "ESPANA",
  "Alemania"       = "ALEMANIA",
  "Italia"         = "ITALIA",
  "Europa (otros)" = paste0("FRANCIA|BELGICA|SUECIA|DINAMARCA|NORUEGA|FINLANDIA|",
                            "POLONIA|PORTUGAL|IRLANDA|GRECIA|RUSIA|SUIZA|LITUANIA|",
                            "LETONIA|ESTONIA|UCRANIA|AUSTRIA|CHECA|RUMANIA|MALTA|CHIPRE|",
                            "BULGARIA|ALBANIA|CROACIA|ESLOVENIA|ESLOVAQUIA|HUNGRIA|SERBIA|",
                            "ISLANDIA|LUXEMBURGO|MONTENEGRO|MACEDONIA|GEORGIA"),
  "India"          = "INDIA",
  "Taiwán"         = "TAIWAN",
  "Corea del Sur"  = "COREA",
  "Japón"          = "JAPON",
  "Asia (otros)"   = paste0("THAILANDIA|TAILANDIA|VIETNAM|SINGAPUR|MALASIA|INDONESIA|",
                            "FILIPINAS|BANGLADESH|CAMBODIA|SRI LANKA|PAKISTAN"),
  "Brasil"         = "BRASIL",
  "Colombia"       = "COLOMBIA",
  "Ecuador"        = "ECUADOR",
  "México"         = "MEXICO",
  "Argentina"      = "ARGENTINA",
  "Latinoamérica (otros)" = paste0("PERU|BOLIVIA|PARAGUAY|URUGUAY|VENEZUELA|COSTA RICA|PANAMA|GUATEMALA|",
                            "DOMINICANA|EL SALVADOR|HONDURAS|NICARAGUA|CUBA|MARTINICA|",
                            "GUADELOUPE|GUADALUPE|TERR[A-Z.]* ?FRAN|TER[A-Z.]* ?HOLAN|ARUBA|CURAZAO|",
                            "TRINIDAD|JAMAICA|HAITI|BAHAMAS|BARBADOS|GUYANA|SURINAM|BELICE"),
  "Canadá"         = "CANADA",
  "Oceanía"        = "NUEVA ZELAND|AUSTRALIA|NUEVA CALEDONIA|POLINESIA|FIJI|SAMOA|TAHITI",
  "Medio Oriente y África" = paste0("ARABIA|EMIR|ISRAEL|QATAR|KUWAIT|BAHREIN|OMAN|JORDANIA|",
                                    "LIBANO|TURQUIA|IRAK|IRAN|EGIPTO|LIBIA|ARGELIA|MARRUECOS|",
                                    "TUNEZ|SUDAN|SENEGAL|NIGERIA|ETIOPIA|SUDAFRICA|KENIA|GHANA|",
                                    "COSTA DE MARFIL|ANGOLA|MAURICIO")
)

# Región de cada mercado (para comparar con la agrupación anterior y ordenar listas)
REGION_MERCADO <- c(
  "Países Bajos" = "Europa", "Reino Unido" = "Europa", "España" = "Europa", "Alemania" = "Europa",
  "Italia" = "Europa", "Europa (otros)" = "Europa",
  "India" = "Asia (otros)", "Taiwán" = "Asia (otros)", "Corea del Sur" = "Asia (otros)",
  "Japón" = "Asia (otros)", "Asia (otros)" = "Asia (otros)",
  "Brasil" = "Latinoamérica", "Colombia" = "Latinoamérica", "Ecuador" = "Latinoamérica",
  "México" = "Latinoamérica", "Argentina" = "Latinoamérica", "Latinoamérica (otros)" = "Latinoamérica"
)
# Mercados ordenados por volumen, con los grupos («Europa (otros)»... y "Otros") al final:
# un grupo de países sueltos no sirve como mercado principal ni como primera opción.
ordenar_mercados <- function(kilos_por_mercado) {
  k <- kilos_por_mercado[order(-kilos_por_mercado)]
  grupo <- es_grupo(names(k))
  c(names(k)[!grupo], names(k)[grupo])
}
es_grupo <- function(mercado) grepl("\\(otros\\)$", mercado) | mercado == "Otros"

region_de <- function(mercado) {
  r <- unname(REGION_MERCADO[mercado])
  ifelse(is.na(r), mercado, r)
}

# País en mayúsculas y sin tildes, como las glosas de Aduanas («España» -> «ESPANA»).
# Se aplica a Aduanas y a ODEPA, así ambas fuentes escriben igual cada país.
normalizar_pais <- function(pais) toupper(trimws(iconv(enc2utf8(pais), to = "ASCII//TRANSLIT")))

asignar_mercado <- function(pais) {
  p <- normalizar_pais(pais)
  out <- rep("Otros", length(p))
  asignado <- rep(FALSE, length(p))
  for (m in names(MERCADOS)) {
    hit <- !asignado & grepl(MERCADOS[[m]], p)
    out[hit] <- m
    asignado <- asignado | hit
  }
  out
}

# Mezcla con el precio del año anterior ----------------------------------------
# Desde el segundo mes después de hoy, el modelo solo no rinde mejor que suponer el
# precio del mismo mes del año anterior (validación realista). Promediar ambos fue lo
# mejor entre los modelos probados en esos plazos (2–4 meses: 9,5% -> 9,3% de error;
# 5–10 meses: 9,0% -> 8,9%). La mezcla desplaza mediana y rango por igual.
#   desde_meses: meses después del último dato publicado (Aduanas va ~2 meses atrás,
#                así que 4 = "2 meses adelante desde hoy")
MEZCLA <- list(desde_meses = 4, peso_anio_anterior = 0.5)

# Limpieza -------------------------------------------------------------------
LIMPIEZA <- list(
  fob_kg_min = 0.10,   # US$/kg: descarta registros con precio implausible
  fob_kg_max = 40,
  kilos_min_mes = 20000, # kg mínimos por especie-mercado-mes para usar el precio
  # Fracción del mayor mes de los últimos 12 que debe alcanzar un mes para servir de
  # "último precio" o "precio de hace 12 meses" en el modelo (ver meses_relevantes()).
  # 0 = cualquier mes con envíos. Si se cambia, hay que re-entrenar el modelo.
  frac_relevante = 0.01
)

# Ancho mínimo del rango antes de calibrarlo ----------------------------------------------
# Cada lado del rango P10–P90 del modelo parte de al menos RANGO_PISO x mediana antes de
# multiplicarlo por su factor de calibración (factores_rango() en R/validacion.R). Con 0,05,
# el lado alto de la cereza a China en enero (±14% en el modelo, ~30% de error real) llevaba
# el factor a 9,4, que deformaba los demás meses (nov-2027: P90 de US$ 21). Validación dic-2026
# (calibra con la primera mitad de los orígenes, evalúa en la segunda, ponderado por kilos):
# 0,05 -> cobertura 75,0%, 5,0% de meses «muy inciertos»; 0,20 -> 79,6% y 2,6%; 0,25 -> 85,0%.
# Si se cambia, hay que re-entrenar.
RANGO_PISO <- 0.20

# Qué estimaciones se muestran ------------------------------------------------------
#   frac_peak  un mes cuyo volumen típico no llega a esta fracción del mes de más
#              volumen de la especie-mercado se muestra como «envíos marginales, sin
#              estimación» (el modelo lo sigue pronosticando para encadenar los meses).
#   ratio_max  si P90/P10 supera este valor (o P10 < p10_min x P50), el rango se muestra
#              como «muy incierto» en vez de los números. Con 4 y RANGO_PISO 0,20, en
#              dic-2026 quedaban así 24 de 1.470 meses visibles (con 3, 67). La cereza a
#              China en enero queda en 2,4 (antes de RANGO_PISO, 3,8).
#   frac_destacado  la portada muestra el mes de más volumen de la primera temporada
#              (meses seguidos no marginales) que llega a esta fracción del mes peak.
VISIBLE <- list(frac_peak = 0.05, ratio_max = 4, p10_min = 0.3, frac_destacado = 0.5)

# Ajuste con el valor final de ODEPA ---------------------------------------------------
# El FOB declarado de cada especie-mercado-mes se multiplica por un factor = valor final
# de ODEPA / FOB declarado en los DUS (R/fuente_odepa.R y factores_odepa() en R/dataset.R):
#   factor nacional     de la especie-mes, todos los países; si el mes es chico (menos de
#                       fob_min_musd US$ millones declarados), el de su temporada jul–jun:
#                       en envíos marginales el cociente es ruido.
#   factor del mercado  (FOB ODEPA + K x factor nacional) / (FOB declarado + K), con
#                       K = k_mercado_musd US$ millones: en mercados-mes chicos se acerca
#                       al nacional.
#   factor_min/max      tope del factor.
#   meses_provisorio    en los últimos N meses del boletín, ODEPA aún no tiene los IVV
#                       (el FOB es casi el declarado): se usa el factor típico.
#   anios_tipico        años previos para el factor típico (mediana del mismo mes del año
#                       en el mercado; si no hay, la nacional). También en la validación
#                       realista, para los meses cuyo valor final aún no existía.
#   tolerancia_revision cambio relativo de un especie-mes (de al menos valor_min_musd) que
#                       obliga a guardar la serie nueva de ODEPA y reentrenar.
#   entrena_ajustado    especies cuyo modelo aprende del precio ajustado. En el resto
#                       aprende del declarado, pero el rango y el error se calibran siempre
#                       contra el valor final. Validación dic-2026 (56 orígenes, error
#                       contra el valor final por mercado): el modelo anterior (factor
#                       nacional del Banco Central en kiwi, manzana, pera y palta) 17,98%;
#                       con el factor del mercado en esas 4 y en mandarina y durazno,
#                       17,53% (palta 21,3% -> 18,1%, mandarina 19,9% -> 16,9%), misma
#                       cobertura. En las 11 especies, 18,52%: cereza 25% -> 32%; arándano
#                       y limón también empeoran (su diferencia con el valor final cambia
#                       mucho de un año a otro).
AJUSTE <- list(fob_min_musd = 5, k_mercado_musd = 1, factor_min = 0.5, factor_max = 2,
               meses_provisorio = 6, anios_tipico = 3,
               tolerancia_revision = 0.01, valor_min_musd = 1,
               entrena_ajustado = c("Kiwi", "Manzana", "Pera", "Palta", "Mandarina", "Durazno y nectarín"))

# Consignación ---------------------------------------------------------------------
# Especies que se venden mayormente en consignación: el FOB que declaran los DUS es
# provisorio y el valor final (Informe de Variación de Valor) puede ser muy distinto.
# Se marcan en la app si menos de `umbral_firme` del volumen de los últimos `meses`
# se vendió a firme. Con 0,20 quedan marcadas cereza, arándano, uva, ciruela, durazno,
# palta y cítricos (≤12% a firme); no pera, kiwi ni manzana (23–42%), en las que lo
# declarado difirió del valor final solo ±5–9% por temporada.
CONSIGNACION <- list(umbral_firme = 0.20, meses = 36)

# Marca ----------------------------------------------------------------------------
# Quién ofrece el dashboard y a dónde llevan los botones de contacto. Con
# contacto = NA los botones "Contáctanos" y el llamado final de la
# portada no se muestran. Pegar aquí la URL de la página de contacto del sitio.
MARCA <- list(
  nombre    = "Huerto Frutal",
  producto  = "Fruta fresca de Chile · Precios de exportación",
  contacto  = NA_character_,   # URL de la página de contacto, p. ej. "https://<sitio>/contacto"
  sitio     = NA_character_,   # sitio web de la empresa (pie de página)
  # TRUE mientras la marca sea ficticia: el pie dice que es de demostración
  demostracion = TRUE
)
