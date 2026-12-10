# Proposal

## Why

Al cambiar especie, mercado o filtros, el dashboard tarda varios segundos en responder: cada gráfico se reconstruye entero y, en la pestaña Estimación, además se recalcula el pronóstico de temporada (2–5 s por especie-mercado, medido). La app debe sentirse instantánea al explorar.

## What Changes

- Los gráficos de Estimación e Histórico se dibujan una sola vez por sesión; después solo se actualizan sus datos, colores y visibilidad desde el servidor (proxy de plotly), sin recrear el gráfico.
- El pronóstico de temporada de todas las combinaciones especie-mercado se calcula en lote (un llamado al modelo por mes de horizonte, no uno por combinación) y queda guardado en `models/pronosticos.rds`. La app lo lee al iniciar; si falta o es más antiguo que el dataset o el modelo, lo calcula una vez y lo guarda.
- Se quitan las esperas artificiales de 400 ms al cambiar especie o mercado. La espera al escribir el volumen baja a 250 ms y pasa a aplicarse a los parámetros del escenario, no a la predicción: hoy `debounce()` igual predice cada estado intermedio (hasta 3 predicciones por cambio de especie). Las predicciones ya vistas quedan en caché.
- Al cambiar la especie, el servidor fija de inmediato el mercado (o los mercados) que corresponden, sin esperar a que el navegador devuelva el selector: el gráfico salta directo a la combinación nueva.
- Al iniciar la app se precalienta lo que es lento la primera vez en cada proceso (tema, primer gráfico, primera predicción).
- Los valores del pronóstico no cambian. No obliga a re-descargar datos ni a re-entrenar el modelo; `actualizar_todo.R` pasa a generar también los pronósticos.

## Capabilities

### New Capabilities

### Modified Capabilities
- `modelo-precio`: el pronóstico de temporada se precalcula para todas las combinaciones y se guarda junto al modelo.
- `dashboard-estimacion`: el gráfico se actualiza sin redibujarse al cambiar especie o mercado.
- `dashboard-historico`: los gráficos se actualizan sin redibujarse al cambiar filtros.

## Impact

- `R/modelo.R` (pronóstico en lote), `R/graficos.R` (ayuda para actualizar trazos), `R/config.R` (ruta nueva).
- `modules/mod_prediccion.R`, `modules/mod_historico.R`, `app.R`.
- `scripts/04_entrenar_modelo.R` guarda `models/pronosticos.rds`.
- `tests/test_app.R`. Sin dependencias nuevas.
