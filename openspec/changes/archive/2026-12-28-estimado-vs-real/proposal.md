# Proposal

## Why

La pestaña Modelo muestra el error de las pruebas en general (17,5%, 8 de cada 10 en el rango), pero el usuario consulta una fruta y un mercado. No puede ver si, para su cereza a China, la app ha acertado o fallado en los últimos meses. Mostrar mes a mes lo estimado, su rango y el valor final es la forma más directa de que el usuario juzgue cuánto confiar en la cifra.

La app se publicó en 2026: no hay suficientes estimaciones publicadas que comparar. Sí existen las de la validación realista, en la que el modelo se reentrenó en cada fecha con solo los datos disponibles entonces. Su rango se calibra aquí solo con los resultados que ya se conocían en esa fecha. Con eso, desde 2019 el valor final cayó dentro del rango en 83% de 7.136 estimaciones (dic-2026); en cereza a China quedaron fuera enero a marzo de 2025 y enero y febrero de 2026.

## What Changes

- `historial_estimaciones(bt)` en `R/validacion.R`: de la validación realista, la estimación del mes actual y siguiente de cada especie-mercado-mes, con su rango calibrado solo con lo conocido en su fecha y el valor final. Se guarda en el resumen de la validación (`obj$validacion$historial`).
- **Estimación:** panel «Lo que estimamos vs lo que pasó» debajo del gráfico, para la especie-mercado elegida: gráfico de los últimos 36 meses (rango, valor central y valor final, marcado si cayó fuera) y una frase con cuántas veces cayó dentro del rango y el error típico.
- `models/modelo.rds` se actualiza agregando el historial, calculado con la validación guardada del mismo dataset. El modelo no se reentrena y sus cifras no cambian.

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `modelo-precio`: se agrega el requisito «Historial de estimaciones».
- `dashboard-estimacion`: se agrega el requisito «Lo que estimamos vs lo que pasó».

## Impact

- `R/validacion.R`, `modules/mod_prediccion.R`, `www/css/estilos.css`.
- `models/modelo.rds` (solo el resumen de la validación).
- `tests/test_app.R`, README y la pestaña de metodología.
