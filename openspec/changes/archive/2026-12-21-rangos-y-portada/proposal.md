# Proposal

## Why

La portada mostraba, para cada fruta, el primer mes pronosticado, que muchas veces era un mes de envíos marginales: la cereza a China en noviembre (cerca de 3% del volumen de enero) con un rango de US$ 3,02–19,28, y la uva a Estados Unidos en diciembre con US$ 1,44–8,09. Con el umbral de temporada vigente (1% del mayor mes), el pronóstico incluía meses con 0,3–3% del mes peak, cuyos precios son atípicos y cuyos rangos no sirven para planificar.

## What Changes

- `VISIBLE` en `R/config.R`: un mes con menos de 5% del volumen del mes peak de la especie-mercado se muestra como «envíos marginales, sin estimación»; si P90/P10 > 4 o P10 < 0,3 × P50, el rango se muestra como «muy incierto». Con 4, quedaban así 15 de 530 meses, casi todos de mercados chicos; con 3 también quedaba el mes peak de la cereza a China.
- Los pronósticos se marcan al cargarlos (`marcar_visibles()`); el modelo sigue pronosticando los meses marginales para encadenar los siguientes. **No obliga a re-entrenar.**
- Portada: cada tarjeta muestra el mes peak de la temporada en curso o la siguiente (`mes_destacado()`), nunca un mes que ya pasó. La cereza pasa de noviembre a enero, la uva de diciembre a marzo y la manzana a julio.
- Estimación: preselecciona el mismo mes que la tarjeta; marca los meses de envíos marginales; sin precio ni rango en meses marginales o fuera de temporada.
- Volumen supuesto: se midió con la validación realista (desde 2019, contra el valor final) si conviene cambiar la mediana de 3 años. Error hacia adelante: mediana 14,0%, máximo entre mediana y último año 14,1%, último año con tendencia 14,1%; la mediana también erró menos el volumen (31% frente a 32% y 42%). Se deja la mediana.

## Capabilities

### Modified Capabilities
- `dashboard-general`: la tarjeta de la portada muestra el mes peak.
- `dashboard-estimacion`: meses sin estimación, rango muy incierto y mes preseleccionado.

## Impact

- `R/config.R`, `R/modelo.R`, `R/inicio.R`, `modules/mod_inicio.R`, `modules/mod_prediccion.R`, `tests/test_app.R`, `README.md`.
- Sin cambios en datos ni modelos.
