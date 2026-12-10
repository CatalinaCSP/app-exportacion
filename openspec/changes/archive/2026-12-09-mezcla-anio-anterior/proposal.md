## Why

En la validación realista, más allá del mes siguiente el modelo queda más cerca del precio real que el precio del año anterior en solo 46–47% de las estimaciones, y tiene un error casi igual (9,5% contra 9,6% a 2–4 meses). Se probaron cuatro alternativas con la misma validación: la mejor en esos plazos fue promediar el modelo con el precio del año anterior.

## What Changes

- Desde 4 meses después del último dato publicado (2 meses adelante desde hoy), la estimación es el promedio de la mediana del modelo y del precio observado del mismo mes del año anterior. P10 y P90 se desplazan en la misma cantidad.
- El pronóstico encadenado de un mes al siguiente sigue usando la mediana del modelo.
- La calibración del rango y las cifras de validación se calculan sobre la estimación mezclada.
- La tabla de datos de Estimación indica cómo se estimó cada mes; las pestañas Modelo y Acerca de explican la mezcla.

## Capabilities

### Modified Capabilities
- `modelo-precio`: nueva regla de mezcla con el precio del año anterior.

## Impact

- `R/config.R` (`MEZCLA`), `R/modelo.R`, `modules/mod_prediccion.R`, `modules/mod_modelo.R`, `app.R`, `README.md`, `tests/test_app.R`.
- Obliga a re-entrenar: la validación, la calibración y los pronósticos guardados cambian. No obliga a re-descargar datos.
