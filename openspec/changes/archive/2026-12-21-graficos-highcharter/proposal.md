# Proposal

## Why

Los gráficos del dashboard usan plotly. Se quiere migrarlos todos a highcharter (Highcharts) para tener un estilo más pulido y coherente, tooltips compartidos más legibles, números en formato chileno (coma decimal, punto de miles) y textos de la interfaz del gráfico en español, manteniendo la respuesta inmediata lograda con la actualización por proxy.

## What Changes

- Los seis gráficos de las pestañas Estimación (serie y pronóstico), Histórico (precio mensual, perfil de temporada, volumen) y Modelo (real vs. estimado, importancia de variables) pasan de plotly a highcharter.
- Se mantiene el patrón de dibujar una vez y actualizar por proxy: cada gráfico se crea con series vacías de id fijo y después se actualizan datos, colores y visibilidad con un solo `chart.update` (un único redibujo).
- La banda P10–P90 pasa a ser una serie de rango (`arearange`) y el rango del mes seleccionado una barra de error nativa: desaparece el polígono armado a mano.
- Los tooltips y ejes muestran los números en formato chileno y los meses en español.
- Los minigráficos SVG de la portada no cambian (no usan librería de gráficos).
- `plotly` deja de ser dependencia; entra `highcharter`.
- El proyecto pasa de R 4.2.1 a R 4.6.2 (la versión instalada en el equipo de desarrollo): `renv.lock` se regenera con las versiones actuales de los paquetes y la imagen Docker pasa a `rocker/r-ver:4.6.2`.
- No obliga a re-descargar datos ni a re-entrenar el modelo: `models/modelo.rds` se carga y predice igual con R 4.6.2 (verificado con la prueba de humo).

## Capabilities

### New Capabilities

### Modified Capabilities
- `dashboard-estimacion`: el gráfico de serie y pronóstico muestra los valores en formato chileno.
- `dashboard-historico`: los gráficos muestran los valores en formato chileno.
- `dashboard-modelo`: el gráfico de precio real vs. estimado muestra todas las estimaciones de la validación.

## Impact

- `R/graficos.R` (estilo base, utilidades de puntos y proxy), `modules/mod_prediccion.R`, `modules/mod_historico.R`, `modules/mod_modelo.R`, `app.R` (precalentamiento).
- `scripts/00_instalar_paquetes.R` y `renv.lock`: `highcharter` en vez de `plotly`; lockfile en R 4.6.2.
- `Dockerfile` (R 4.6.2, binarios para Ubuntu 26.04), `README.md`, `openspec/config.yaml`.
- `tests/test_app.R`: verifica las actualizaciones por proxy en el formato de Highcharts.
