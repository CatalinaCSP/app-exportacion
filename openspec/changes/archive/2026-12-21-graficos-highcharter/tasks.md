# Tasks

## 1. Base común

- [x] 1.1 `R/graficos.R`: `grafico_base()` (estilo, idioma y formato chileno), `ms()`, `color_alfa()`, `puntos()`; quitar `estilo_plotly()` y `poligono_banda()`
- [x] 1.2 `actualizar_series()` con `highchartProxy` + `hcpxy_update` (un solo redibujo, id con namespace del módulo) y `avisar_listo()` para widgets highcharter

## 2. Gráficos

- [x] 2.1 Estimación: series fijas (observado, banda `arearange`, mediana, mes, `errorbar`) y observadores de serie y escenario
- [x] 2.2 Histórico: una serie fija por mercado en precio, temporada y volumen apilado; leyenda solo con mercados con datos
- [x] 2.3 Modelo: dispersión real vs. estimado (todas las estimaciones) e importancia de variables en barras horizontales
- [x] 2.4 `app.R`: precalentar highcharter en vez de plotly

## 3. Dependencias

- [x] 3.1 `scripts/00_instalar_paquetes.R`: `highcharter` en vez de `plotly`
- [x] 3.2 `renv.lock`: agregar `highcharter` y sus dependencias, quitar `plotly`

## 3b. R 4.6.2

- [x] 3b.1 Regenerar `renv.lock` con R 4.6.2
- [x] 3b.2 `Dockerfile`: `rocker/r-ver:4.6.2` y binarios de Posit Package Manager para Ubuntu 26.04
- [x] 3b.3 Fechas de los ejes en español con Highcharts 12 (`lang.locale`)
- [x] 3b.4 `README.md` y `openspec/config.yaml`: versión de R y stack

## 4. Verificación

- [x] 4.1 Adaptar `tests/test_app.R` a las series de Highcharts (ids, `data`, JSON del proxy, formato chileno)
- [x] 4.2 Probar en navegador (Edge sin ventana): sin errores JS, gráficos sin recrearse al cambiar especie, todas las series con datos
- [x] 4.3 Correr `Rscript tests/test_app.R` (con R 4.6.2)
