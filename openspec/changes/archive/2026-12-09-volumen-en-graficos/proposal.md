# Proposal

## Why

En los gráficos de precio, un mes con 40 t pesa a la vista lo mismo que uno con 300.000 t: los envíos mínimos fuera de temporada (y precios extremos como 15,4 US$/kg en octubre de 2025 para cereza a China, con 65 t) parecen tan relevantes como la temporada. Además, el "% a firme" salía vacío en el 67% del panel por un error al armarlo.

## What Changes

- Estimación: el tamaño de cada punto (observado y pronóstico) indica el volumen del mes; al pasar el mouse se ven las toneladas y el % a firme (o las toneladas supuestas en el pronóstico).
- Histórico: al pasar el mouse por el precio se ven las toneladas del mes.
- Corrección: el % a firme se calcula para todas las especie-mercado-mes con datos de Aduanas (antes quedaba vacío cuando el mercado reunía más de un país). Requiere reconstruir el dataset (`scripts/03_construir_dataset.R`); no requiere re-descargar datos ni re-entrenar: el modelo no usa esa columna y los pronósticos no cambian.

## Capabilities

### New Capabilities

### Modified Capabilities
- `dashboard-estimacion`: el gráfico muestra el volumen de cada mes.
- `dashboard-historico`: el gráfico de precio muestra las toneladas al pasar el mouse.
- `panel-mensual`: se precisa que el % a firme siempre se calcula con datos de Aduanas.

## Impact

- `R/dataset.R`, `R/graficos.R`, `modules/mod_prediccion.R`, `modules/mod_historico.R`, `tests/test_app.R`; `data/processed/dataset.rds` reconstruido.
