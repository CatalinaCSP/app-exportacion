## Why

La validación del modelo era optimista: predecía 1 mes adelante conociendo el volumen real y el precio real del mes anterior, algo que en el uso del dashboard no se sabe. Medido como se usa (pronóstico recursivo desde varios momentos del pasado, con volumen supuesto), el modelo rinde parecido a suponer el precio del año anterior más allá del mes actual, y el rango P10–P90 de cereza y ciruela a China acertaba solo 5–6 de cada 10 veces. El dashboard y la portada mostraban cifras que no se sostenían.

## What Changes

- Validación realista (`R/validacion.R`): 18 orígenes desde oct 2023, cada uno entrena con los datos disponibles a esa fecha y pronostica 12 meses como el dashboard; se compara con lo real y con dos métodos simples. Se ejecuta en `scripts/04_entrenar_modelo.R` y se guarda en el modelo.
- Rangos P10–P90 calibrados con esos errores (factor por especie-mercado, especie o global; nunca se angostan).
- Pestaña Modelo, portada y Acerca de muestran las cifras realistas y lo que el modelo no hace. La estimación muestra el error típico de su especie-mercado y avisa cuando es alto o el mes está a más de un mes de hoy.
- Se probó y descartó una variable de Año Nuevo Chino (empeoraba cereza y ciruela a China).
- Requiere re-entrenar (`scripts/04_entrenar_modelo.R`, ~3 minutos más); no requiere re-descargar.

## Capabilities

### Modified Capabilities
- `modelo-precio`: validación realista y rangos calibrados.
- `dashboard-modelo`: resumen y detalle con la validación realista.
- `dashboard-estimacion`: error típico y avisos de confiabilidad.
- `dashboard-general`: mensaje de la portada.

## Impact

`R/validacion.R` (nuevo), `R/modelo.R`, `scripts/04_entrenar_modelo.R`, `modules/mod_modelo.R`, `modules/mod_prediccion.R`, `modules/mod_inicio.R`, `app.R`, `tests/test_app.R`, `models/*.rds`.
