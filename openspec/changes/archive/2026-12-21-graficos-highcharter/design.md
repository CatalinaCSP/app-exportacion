# Design

## Context

Ver proposal.md – Why. Los gráficos se dibujan una vez por sesión y se actualizan por proxy (cambio `graficos-respuesta-inmediata`); la migración debe conservar ese comportamiento. Se desarrolló con highcharter 0.9.4 (Highcharts 9.3.1) y, al cambiar el equipo a R 4.6.2, se verificó con highcharter 12.6.0 (Highcharts 12), que es la que fija `renv.lock`. Ambas traen `highcharts-more` para rangos y barras de error.

## Goals / Non-Goals

**Goals:** los seis gráficos en highcharter con el mismo contenido y colores; actualización sin recrear el gráfico; formato chileno de números y meses en español.

**Non-Goals:** cambiar los datos, el modelo o el pronóstico; los minigráficos SVG de la portada (no usan librería de gráficos); las tablas.

## Decisions

1. **Estilo base común (`grafico_base()`).** Reemplaza a `estilo_plotly()`: fuente, ejes (grilla solo horizontal), leyenda arriba a la izquierda, tooltip compartido, sin créditos ni menú de exportación, sin etiquetas automáticas sobre las líneas (el módulo `series-label` que carga highcharter duplicaría la leyenda). El idioma (`lang`: coma decimal, punto de miles, meses) se fija en las opciones globales de cada widget, así los formatos `{point.y:,.2f}` salen en formato chileno. Highcharts 12 formatea las fechas de los ejes con `Intl` según `lang.locale`, no con la lista de meses: se fija `locale = "es-CL"` (sin eso los ejes decían «Jan 2023»).
2. **Proxy con un solo `chart.update`.** `actualizar_series(id, session, series)` envía `hcpxy_update(series = ...)`: Highcharts empareja cada elemento por `id` y aplica todos los cambios con un único redibujo, igual que el `restyle` de plotly. Las series que no se nombran quedan como estaban (el escenario actualiza solo `mes` y `rango`). `highchartProxy` no agrega el namespace del módulo (plotlyProxy sí): se agrega con `session$ns(id)`. Hallado al probar en el navegador; la prueba sin navegador no lo detecta.
3. **Señal "gráfico listo".** Se conserva `avisar_listo()` con `htmlwidgets::onRender`: Highcharts crea el gráfico de forma síncrona en `renderValue`, así que al correr `onRender` ya existe.
4. **Puntos como objetos.** `puntos(x = , y = , ...)` arma `[{x, y, t}, ...]`; los NA viajan como `null` y Highcharts corta la línea ahí (reemplaza a `connectgaps = FALSE`). Campos extra (`t`, `n`, `rango`, `nombre`) alimentan los tooltips; `marker.radius` por punto da el tamaño según volumen. Fechas en milisegundos UTC (`ms()`). `turboThreshold = 0`: con más de 1000 puntos como objetos Highcharts no dibuja nada (le pasaba a la dispersión del Modelo).
5. **Banda y rango nativos.** La banda P10–P90 es `arearange` (`{x, low, high}`, con `null` en meses sin pronóstico) y el rango del mes seleccionado es `errorbar` enlazado al rombo (`linkedTo`). Se elimina `poligono_banda()`.
6. **Visibilidad y leyenda.** En Histórico cada mercado tiene una serie fija; al actualizar se fijan `visible` y `showInLegend` según haya datos, para que la leyenda muestre solo los mercados elegidos (en plotly, `visible = FALSE` ya los sacaba de la leyenda).

7. **R 4.6.2.** `renv.lock` se regenera con `renv::snapshot()` sobre los paquetes de `scripts/00_instalar_paquetes.R` (91 paquetes, todos de CRAN). Docker usa `rocker/r-ver:4.6.2`, basada en Ubuntu 26.04 («resolute»), y los binarios de Posit Package Manager para esa versión.

## Risks / Trade-offs

- [Highcharts es gratis para uso no comercial; el uso comercial requiere licencia] → decisión del dueño del producto antes de publicar con fines comerciales.
- [highcharter trae dependencias pesadas (quantmod, xts, igraph...)] → en Docker se instalan como binarios de Posit Package Manager; `renv.lock` las fija.
- [Salto grande de versiones (p. ej. shiny 1.7 → 1.16, dplyr 1.0 → 1.2)] → la prueba de humo y la revisión en navegador pasan con R 4.6.2; el `docker build` no se probó en este equipo (no hay Docker).
- [Animación de 250 ms en cada actualización] → corta; no retrasa la respuesta, solo la suaviza.

Comparación con el modelo actual: no aplica, el modelo no cambia.
