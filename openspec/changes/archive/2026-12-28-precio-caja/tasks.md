# Tasks

## 1. Formato de caja

- [x] 1.1 `CAJA_KG` y `caja_kg(especie)` en `R/config.R` (kilos netos de la caja típica; NA si la especie no tiene)

## 2. Pestañas

- [x] 2.1 Estimación: campo «Kilos por caja» (formato típico al cambiar de especie, editable), equivalente por caja en la tarjeta del precio y en la del rango, y nota de que es un formato de referencia
- [x] 2.2 Inicio: equivalente por caja típica bajo el precio por kilo de cada tarjeta

## 3. Pruebas y cierre

- [x] 3.1 `tests/test_app.R`: `caja_kg()`, tarjetas de Estimación con el formato típico y con otro peso, Inicio con el equivalente
- [x] 3.2 README y la pestaña de metodología
- [x] 3.3 Correr `Rscript tests/test_app.R`: debe terminar con «app ok»
