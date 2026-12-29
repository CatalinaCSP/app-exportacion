# App Exportación

Dashboard en Shiny (R) que estima el **precio FOB de exportación (US$/kg)** de la fruta
fresca chilena por especie, mercado de destino y mes, con un rango probable (P10–P90).

## Puesta en marcha

Desde la raíz del proyecto:

```sh
Rscript scripts/00_instalar_paquetes.R   # una vez
Rscript scripts/actualizar_todo.R        # descarga datos, arma el dataset y entrena el modelo
Rscript -e "shiny::runApp()"             # abre el dashboard
```

La primera descarga de Aduanas (2015 a hoy, unos 140 archivos mensuales) tarda alrededor
de 30 minutos. Después, `actualizar_todo.R` baja solo los meses nuevos.

Las versiones exactas de R (4.6.2) y de los paquetes están en `renv.lock`. Para
reproducirlas en otro equipo: `Rscript -e "renv::restore(lockfile = 'renv.lock')"`.

### Marca y contacto

En [R/config.R](R/config.R), lista `MARCA`: nombre de la empresa, `contacto` (URL de la
página de contacto) y `sitio`. Mientras `contacto` sea `NA`, los botones «Contáctanos» y la
sección final de la portada no se muestran.

La marca que se muestra es la de una exportadora ficticia (hoy «Huerto Frutal»); Inference
aparece solo como crédito en el pie. Mientras `MARCA$demostracion` sea `TRUE`, el pie dice
que es una marca de demostración; con una empresa real, ponerlo en `FALSE`. Los colores de la interfaz están en
[R/graficos.R](R/graficos.R) (`COLOR_MARCA`, `COLOR_ACENTO`, `COLOR_FONDO`) y repetidos como
variables al inicio de [www/css/estilos.css](www/css/estilos.css): si se cambian, cambiar ambos.

## Actualización mensual

Calendario de las fuentes: ODEPA publica el mes M en su Boletín de fruta cerca del día 25
del mes siguiente, y Aduanas lo sube a datos.gob.cl cerca del último día de ese mes (octubre
de 2026: ODEPA el 25-nov, Aduanas el 30-nov). Por eso, a fines de diciembre debieran llegar
los datos de noviembre. `scripts/actualizar_todo.R`:

- descarga solo los meses nuevos de Aduanas, los meses de ODEPA que Aduanas aún no publica y
  el dólar;
- si no llegó nada nuevo, **no reentrena** (termina en segundos); con `--forzar` reentrena igual;
- si ODEPA adelanta un mes, reentrena con él, y vuelve a hacerlo cuando llega el mismo mes desde
  Aduanas (que lo reemplaza);
- deja un registro en `logs/actualizacion_AAAAMM.log` y termina con error si algún paso falla.

La app en ejecución detecta los archivos nuevos (`dataset.rds`, `modelo.rds`,
`pronosticos.rds`) y los usa desde la siguiente visita, **sin reiniciarla**. Si el último mes
con datos tiene más de 4 meses, el dashboard muestra un aviso de «Datos desactualizados».

Para programarlo, conviene correrlo varias veces en el mes (si no hay datos nuevos no hace
nada), por ejemplo los días 1, 15 y 27, después de ODEPA (~25) y de Aduanas (~30):

```sh
# Windows (Programador de tareas): días 1, 15 y 27 a las 07:00
schtasks /Create /TN "Actualizar precios fruta" /SC MONTHLY /D 1,15,27 /ST 07:00 ^
  /TR "cmd /c cd /d C:\ruta\app-exportacion && Rscript scripts\actualizar_todo.R"

# Linux (crontab -e)
0 7 1,15,27 * * cd /ruta/app-exportacion && Rscript scripts/actualizar_todo.R
```

## Publicar

La app está publicada en <https://catalinacsp.shinyapps.io/precios-exportacion-fruta/>.

El proyecto está preparado para dos caminos:

**shinyapps.io / Posit Connect** (lo más simple). Una vez, configurar la cuenta con
`rsconnect::setAccountInfo(...)`; luego `Rscript scripts/publicar_shinyapps.R` sube solo lo
necesario (~20 MB). Ahí el disco no es persistente: cada mes se actualiza en este equipo y
se vuelve a publicar.

**Servidor propio con Docker** (VPS, Cloud Run, Azure…). `Dockerfile` usa R 4.6.2 y las
versiones de `renv.lock`:

```sh
docker build -t precios-fruta .
docker run -d -p 3838:3838 -v "$PWD/data:/app/data" -v "$PWD/models:/app/models" precios-fruta
```

Con los volúmenes montados, la actualización mensual (cron en el servidor, ver comentario en
el `Dockerfile`) deja los archivos nuevos y la app los toma sola. El `Dockerfile` aún no se
ha probado en un servidor real.

### Credenciales (opcionales)

Copia `.Renviron.example` como `.Renviron` y completa:

| Variable | Para qué | Sin ella |
|---|---|---|
| `BCCH_USER`, `BCCH_PASS` | Dólar observado desde la API del Banco Central | Se usa mindicador.cl (misma serie) |

## Fuentes de datos

| Fuente | Qué aporta | Cómo se obtiene |
|---|---|---|
| **Aduanas** (datos.gob.cl) | FOB y kilos por código arancelario, país y mes. **Base del modelo.** | Automático: [R/fuente_aduanas.R](R/fuente_aduanas.R) |
| **ODEPA** (Boletín de fruta) | **Valor final** (con IVV) por especie, país y mes desde 2015, para el ajuste del precio; y los meses que Aduanas aún no publica (sale unos 5 días antes) | Automático: [R/fuente_odepa.R](R/fuente_odepa.R) deja `data/raw/odepa_historico/valor_final_odepa.csv` (en git) y `data/raw/odepa/boletin_odepa.csv`. También se pueden dejar cifras a mano con el formato de `PLANTILLA_odepa.csv` |
| **Banco Central** | Dólar observado (serie F073.TCO.PRE.Z.D) | Automático: [R/fuente_tipo_cambio.R](R/fuente_tipo_cambio.R) |
| **ODEPA por variedad** (mismo boletín) | FOB y kilos por variedad (según el código arancelario), país y mes, para el panel «Precio por variedad» del Histórico. El modelo no la usa | Automático: `descargar_odepa()` deja `data/raw/odepa_historico/variedades_odepa.csv` (en git), solo si cambia; no obliga a reentrenar |
| **Eurostat** (Comext DS-045409) | Importaciones de la UE por país de origen (toneladas y euros), para ver la competencia en el Histórico. Sin clave; el modelo no la usa | Automático: [R/fuente_eurostat.R](R/fuente_eurostat.R) |

Notas sobre el valor final: en fruta, el FOB de los DUS es el que estima el exportador al
embarcar (casi todo va en consignación); el valor final llega meses después con el Informe de
Variación de Valor (IVV). ODEPA lo incorpora en su Boletín de fruta, por país: en los meses con
más de ~6 meses, su FOB es el valor final (por temporada suma lo mismo que el Banco Central en
la Balanza de pagos, que se usaba hasta dic-2026 pero es nacional y no tiene durazno, mandarina
ni limón). `factores_odepa()` ([R/dataset.R](R/dataset.R)) calcula para cada
especie-mercado-mes el factor = FOB de ODEPA / FOB declarado (en mercados-mes chicos se acerca
al nacional; los últimos 6 meses del boletín, que aún no tienen los IVV, usan el factor típico
de ese mes) y guarda tres precios: `fob_kg_declarado`, `fob_kg_final` (declarado × factor) y
`fob_kg`, el que usa el modelo (el final en kiwi, manzana, pera, palta, mandarina y durazno;
el declarado en el resto, ver `AJUSTE` en [R/config.R](R/config.R)). El error y el rango se
miden siempre contra el valor final de cada mercado. Si ODEPA revisa meses pasados más de 1%,
`actualizar_todo.R` reentrena aunque no haya meses nuevos de Aduanas («Ajuste ODEPA
revisado»).

Notas sobre el dólar: la descarga es incremental (solo pide desde el año del último dato
guardado en `data/raw/bcch/`) y reintenta hasta 3 veces. Si la fuente no responde, se
conservan los datos guardados y la actualización sigue. Para bajar toda la serie de nuevo:
`descargar_tipo_cambio(completo = TRUE)`.

Notas sobre las variedades: la tabla `VARIEDADES` ([R/config.R](R/config.R)) dice qué código va
a qué variedad. Manzana, pera y uva, por variedad (la orgánica va con su variedad); durazno y
nectarín, y mandarina y clementina, por separado; arándano y kiwi, orgánico o convencional.
Cereza, ciruela, limón y palta no tienen apertura útil (`SIN_VARIEDAD`). «Las demás variedades»
y las que no llegan a 1% del volumen de su especie (`VARIEDAD_MIN`) van a «Otras variedades»;
en uva es ~64% del volumen e incluye las variedades nuevas. Los últimos 6 meses del boletín son
provisorios (aún sin IVV). El calibre no está en ningún código.

En la pestaña Estimación, la tabla «Referencia por variedad» multiplica el valor central de la
especie por el premio típico de cada variedad (`premio_variedad()`): la mediana del cociente
precio de la variedad / precio de la especie en ese mercado, en el mismo mes de los 3 años
previos, con valor final y al menos 20 t; si el mercado no tiene esa historia, el de todos los
mercados. Probado en dic-2026 (cociente, desde 2019, ponderado por kilos): sin premio el error
es 6,4% y con él 5,6% (arándano orgánico 20% → 11%, Red Globe 13% → 8%). Se descartó una
estimación completa por variedad con rango propio: contra el precio de cada variedad bajaba el
error solo de 18,8% a 18,2% y su rango contenía ~77% de los casos, no 80%.

Precio por caja: Inicio y Estimación muestran, junto al US$/kg, el equivalente por caja
(precio por kilo × kilos netos de la caja). El peso es el formato más común de cada especie
(`CAJA_KG` en `R/config.R`); en Estimación el usuario puede cambiarlo. No se mide en los datos:
los DUS no traen las cajas por ítem (los bultos van en un anexo aparte, por declaración).

Calculadora de retorno (opcional, plegable, en Estimación; `retorno_productor()` en
[R/retorno.R](R/retorno.R)): del FOB al retorno por caja, por kilo exportado y por kilo entregado
(con el % exportable), en US$ y en pesos con el último dólar observado. Las casillas de costos
vienen vacías a propósito: comisión, materiales, packing, frío y flete cambian mucho entre
exportadoras, packings, calibres y variedades, y no hay datos públicos. Sin costos no muestra
retorno.

Avance de la temporada (Estimación; `avance_temporada()` en [R/temporada.R](R/temporada.R)):
toneladas de la especie en la temporada en curso, por mercado, frente a los mismos meses de la
anterior, y qué parte de su total llevaba la anterior a esa altura. La temporada empieza en
septiembre en cereza, uva, arándano, ciruela y durazno, en julio en palta y en enero en el resto
(`INICIO_TEMPORADA`, uno de los meses de menor volumen del año, para que la cola de una temporada
no se sume a la siguiente). Es contexto, no una señal de precio: en estos datos, el cambio de
volumen de una temporada completa casi no se relaciona con el de su precio (correlación −0,07
en 1.653 especie-mercado-temporadas) y el volumen de los tres primeros meses no anticipa el
precio del resto (+0,12, 434 casos). Se intentó usar precios mayoristas de EE.UU. (USDA) como
señal adelantada; su historia pide una clave de MyMarketNews que no se pudo obtener, y las
series de precios a consumidor del BLS tienen años sin datos.

Notas sobre ODEPA: el Excel «Exportaciones» de cada Boletín de fruta trae, en una hoja por
período («2015-2024», «2025-2026»), mes, país, código arancelario, toneladas y FOB. En los meses
que tienen ambas fuentes, los kilos son exactamente los de Aduanas y el FOB coincide en los
meses recientes; en los meses antiguos, ODEPA ya trae el **valor final** (cereza ene-2025:
ODEPA US$ 1.529 millones, Banco Central 1.539, declarado 1.896). Por eso, como complemento,
solo se usan los meses que Aduanas aún no publica. La API de reportes de ODEPA pide un token no
documentado y no se usa. Si la página del boletín cambia o no responde, la descarga avisa
(«ODEPA no disponible») y la actualización sigue con el valor final guardado.

Notas sobre Aduanas: cada mes es un `.rar` con un `.txt` sin encabezado, separado por `;`,
con 84 campos y coma decimal. Las posiciones de las columnas usadas están en
`ADUANAS_COLUMNAS` y se tomaron del archivo "Metadata Exportaciones" del portal. Los `.txt`
(~90 MB cada uno) no se guardan: solo el agregado mensual en `data/processed/aduanas_mensual/`.
Algunas declaraciones traen la «Ñ» dañada de origen (feb-2026: «ESPAÃ?A»); se lee como «N», y
los países se guardan en mayúsculas sin tildes (`normalizar_pais()`).
Para re-procesar un mes, borrar su `aduanas_AAAA_MM.csv` y correr `actualizar_todo.R`.

Desde dic-2026, datos.gob.cl responde a las descargas automáticas con un desafío anti-bots
(HTTP 202 vacío, encabezado `x-amzn-waf-action`). La descarga lo detecta y el registro dice
«Aduanas no disponible: AAAA-MM (datos.gob.cl bloqueó la descarga automática)», con el enlace
directo del archivo; la actualización sigue con ODEPA. Para traer ese mes: abrir el enlace en el
navegador, dejar el `.rar` en `data/raw/aduanas/` (no va a git) y volver a correr
`actualizar_todo.R`. Un mes ya procesado a mano no se vuelve a bajar, aunque su agregado tenga
otro nombre.

## Modelo

Random forest de regresión por cuantiles (`ranger`), que entrega un valor central y un rango P10–P90.
El valor central es el promedio de los cuantiles 40, 50 y 60: la mediana sola siempre es un
precio ya observado y a veces copiaba justo el del año anterior.
Variables: especie, mercado, mes del año, último precio observado, meses desde ese precio,
precio del mismo mes del año anterior, volumen típico del mes y dólar observado.

La validación ([R/validacion.R](R/validacion.R)) simula el uso real: desde unos 56 momentos
del pasado (cada 2 meses desde julio de 2017) entrena solo con lo disponible a esa fecha,
pronostica 12 meses sin conocer el volumen real y compara con el valor final de cada mercado
(FOB ajustado con ODEPA), frente a dos reglas simples (valor final del año anterior y último
conocido). En cada fecha, los últimos 6 meses usan el factor de ajuste típico, porque el valor
final aún no existía. Más allá del mes siguiente el modelo solo no superaba al precio del año
anterior, así que desde ahí la estimación promedia ambos (`MEZCLA` en
[R/config.R](R/config.R)); entre cuatro alternativas probadas fue la de menor error. Con esas
pruebas se calibra el rango P10–P90 para que contenga ~80% de los
valores finales. Los resultados se ven en la pestaña **Modelo**.

Desempeño actual (dic-2026, datos hasta 2026-10): error 17,5% contra el valor final de cada
mercado, frente a 19,8% de la regla «precio del año anterior»; el rango P10–P90 contiene 82% de
los valores finales. Cada lado del rango se calibra desde un ancho mínimo de 20% de la mediana
(`RANGO_PISO`): con 5%, el rango angosto del modelo en el mes peak de la cereza a China inflaba
su factor y dejaba rangos absurdos (ene-2027: US$ 3,5–13,5/kg; ahora 3,4–8,2). Aun así, la
cereza a China en enero es casi impredecible (auge de 2023-24, desplome de 2024-25): en las
últimas temporadas, solo ~4 de cada 10 valores finales de enero cayeron en el rango. Lo más
difícil: cereza (25%), durazno (25%), uva (21%) y limón (21%). Hasta
dic-2026 el error se medía contra el valor final nacional del Banco Central (14,7%, año anterior
16,3%): la vara por mercado es más exigente, y medido con ella el modelo anterior tenía 18,0%.

En la pestaña Estimación, el panel «Lo que estimamos vs lo que pasó» muestra, para la fruta y el
mercado elegidos, las estimaciones de esas pruebas en los últimos 36 meses (mes actual y siguiente)
junto al valor final (`historial_estimaciones()`, guardado en `obj$validacion$historial`). El rango
de cada una se calibra solo con los resultados de meses anteriores a su fecha, sin mirar el futuro:
así, desde 2019 el valor final cayó dentro en 83% de 7.136 estimaciones (dic-2026). Son
estimaciones de las pruebas, no publicadas: la app existe desde 2026.

Con ese mismo historial, `sesgo_especie()` marca las especies cuyo valor central queda casi
siempre del mismo lado del valor final (al menos 2 de cada 3 estimaciones, mediana a 5% o más).
En dic-2026: ciruela (71% bajo, mediana −11%), uva de mesa (69%, −11%) y kiwi (72%, −9%). En esas
especies el aviso de Estimación lo dice y la tabla «Error por especie» de Modelo lo muestra. Se
informa en vez de corregir: entrenar uva o ciruela con el valor final ya se probó y se descartó.

Probado y descartado (validación realista, dic-2026): que la uva o la ciruela aprendan del
valor final (cada una por separado) casi no cambió el error total (17,49% → 17,44% y 17,46%) y
con la uva la cobertura bajó a 79,5%; sí corrige el sesgo del valor central (uva −12% → +6%,
ciruela −11% → +5% frente al valor final). Una variable con los días al Año Nuevo
Chino no bajó el error de la cereza (24,0% → 24,2%), probablemente porque la cereza aprende del
FOB declarado, que viene suavizado; el volumen supuesto con tendencia o con el último año
tampoco mejoró. Tampoco mejoró usar como variable el volumen que importa la Unión Europea
desde los competidores (Eurostat) un año antes, solo o junto con su crecimiento: el error total
quedó igual (14,7% → 14,6–14,7%) y el de Europa subió (13,8% → 13,9%). Tampoco la variación
interanual del último precio (cuánto más caro o barato que un año antes se vendió el último mes
conocido): 14,67% → 14,68%.
Cómo probar un cambio al modelo, y la tabla completa de lo probado:
[experimentos/README.md](experimentos/README.md).

Qué estimaciones se muestran (`VISIBLE` en [R/config.R](R/config.R)):

- **Envíos marginales:** un mes que típicamente manda menos del 5% del volumen del mes peak
  de esa fruta y mercado no se estima («envíos marginales, sin estimación»). Esos precios
  son atípicos y sus rangos, absurdos (cereza a China en noviembre: US$ 3–19). El modelo los
  sigue pronosticando para encadenar los meses siguientes.
- **Rango muy incierto:** si el P90 supera 4 veces el P10, o el P10 es menor que 0,3 veces el
  valor central, el rango se muestra como «muy incierto» en vez de los números.
- **Portada:** cada tarjeta muestra el mes peak de la temporada en curso o la siguiente, el
  de más volumen, nunca un mes que ya pasó (cereza: enero, no noviembre).

## Estructura

```
app-exportacion/
├── app.R                    # Dashboard (UI + server)
├── R/                       # Funciones (Shiny las carga automáticamente)
│   ├── config.R             #   especies, códigos arancelarios, mercados, rutas
│   ├── fuente_*.R           #   lectura de cada fuente (Aduanas, ODEPA, dólar, Eurostat)
│   ├── dataset.R            #   panel mensual especie x mercado
│   ├── modelo.R             #   entrenamiento y pronóstico
│   ├── validacion.R         #   validación realista y calibración del rango
│   ├── inicio.R             #   portada: logo, panorama por fruta, minigráficos
│   ├── graficos.R           #   paleta y estilo de gráficos
│   └── utils_http.R         #   descargas robustas
├── modules/                 # Módulos Shiny: inicio, estimación, histórico, modelo
├── scripts/                 # 00 instalar · 01 Aduanas · 02 dólar · 03 dataset · 04 modelo
│                            #   actualizar_todo.R (mensual) · publicar_shinyapps.R
├── data/raw/                # Datos crudos (aduanas, odepa, bcch, eurostat)
├── data/processed/          # Agregados, dataset.rds
├── models/                  # modelo.rds, pronosticos.rds (pronósticos de temporada precalculados)
├── www/css/                 # Estilos
├── tests/test_app.R         # Prueba de humo de los módulos
├── experimentos/            # Cómo probar cambios al modelo y lo ya probado
├── openspec/                # Especificación de cada parte (specs/) e historial de cambios
├── renv.lock                # Versiones exactas de R y paquetes
└── Dockerfile               # Imagen para publicar en un servidor propio
```

## Ajustes frecuentes

- **Agregar una especie:** nueva fila en `ESPECIES` ([R/config.R](R/config.R)) con su código arancelario.
- **Reagrupar países:** editar `MERCADOS` en [R/config.R](R/config.R) (y `REGION_MERCADO` si se
  separa un país de su región); hay que re-entrenar. Hoy van solos los países con al menos 5% del
  volumen de su región; Hong Kong va con China (menos de 1% de lo que va a China).
  `scripts/03_construir_dataset.R` lista los países que quedaron en "Otros".
- **Precio en consignación:** parte de la fruta se declara con un FOB provisorio. La columna
  `pct_firme` del dataset indica qué fracción del volumen se vendió a firme.

## Pendiente

- **Competencia en EE.UU.:** la API de comercio del Census pide una clave gratuita
  (api.census.gov/data/key_signup.html). Con ella se podría sumar un panel como el de la UE.
- **Precios en destino (EE.UU.):** probar si el precio mayorista de los mercados de EE.UU.
  (USDA, MyMarketNews) adelanta el FOB del mes. La historia pide una clave gratuita de la API
  de MyMarketNews (en dic-2026 el sitio no respondió desde este equipo).
- **Modelo:** no hay una idea en curso. Lo ya probado está en
  [experimentos/README.md](experimentos/README.md); lo que más falla es la cereza (25%), cuyo
  valor final cambia mucho de un año a otro.
- **Docker:** el `Dockerfile` no se ha probado en un servidor real.
