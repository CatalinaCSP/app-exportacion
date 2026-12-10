# Tasks

## 1. Modelo

- [x] 1.1 `meses_relevantes()` y parámetro `LIMPIEZA$frac_relevante`; usarlo en `calcular_variables()` y `armar_escenario()`
- [x] 1.2 Comparar umbrales en tres orígenes de validación y elegir 1%
- [x] 1.3 Re-entrenar (`scripts/04_entrenar_modelo.R`) y revisar los cambios de pronóstico más grandes

## 2. Dashboard

- [x] 2.1 Escenario sobre la historia con meses pronosticados
- [x] 2.2 Mes del precio de referencia y nota en "Datos que usa la estimación"

## 3. Verificación

- [x] 3.1 Pruebas: referencia salta envíos marginales; escenario por defecto = pronóstico; modelo entrenado con el umbral vigente
- [x] 3.2 Correr `Rscript tests/test_app.R`
