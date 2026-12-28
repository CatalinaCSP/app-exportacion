# Proposal

## Why

La pestaña Estimación da un precio por especie, pero el productor vende una variedad. El Histórico muestra que el precio de una variedad difiere del de su especie: Granny Smith +15% sobre la manzana en EE.UU. 2026-27, arándano orgánico +27% en promedio. Ese premio es bastante estable de un año a otro. En la validación (dic-2026, cociente variedad/especie, ponderado por kilos, desde 2019), suponer que la variedad vale lo mismo que su especie erró 6,4%. Usar el premio del mismo mes y mercado en los 3 años previos erró 5,6%, con la mayor mejora en arándano orgánico (20% → 11%), Red Globe (13% → 8%) y Crimson (21% → 15%).

Se prefiere una versión liviana a una estimación completa por variedad (con selector, rango propio y gráfico). Al probar esa versión completa, el error contra el precio de cada variedad bajó solo de 18,8% a 18,2%, y su rango cubrió ~77% de los casos, no 80%. Basta con decirle a cada productor cuánto más o menos se ha pagado su variedad, sin presentarlo como un pronóstico validado.

## What Changes

- En la pestaña **Estimación**, debajo de las tarjetas, una tabla **«Referencia por variedad»** para las especies con apertura. Tiene una fila por variedad con envíos al mercado: el premio típico frente a la especie (%), si es del mercado o de todos los mercados, y el precio de referencia (valor central de la especie × premio).
- La estimación principal, su rango y el gráfico no cambian: siguen siendo los de la especie.
- **Sin cambios al modelo:** no se re-entrena ni se re-descargan datos. Se usa la serie por variedad que ya se carga para el Histórico.

## Capabilities

### New Capabilities
- `premio-variedad`: cómo se calcula el premio típico de una variedad frente a su especie, con respaldo en todos los mercados.

### Modified Capabilities
- `dashboard-estimacion`: se agrega el requisito de la tabla «Referencia por variedad» (los existentes no cambian).

## Impact

- `R/fuente_odepa.R` (junto a `leer_variedades_odepa()`): función del premio.
- `modules/mod_prediccion.R` y `app.R`: la tabla; el módulo recibe la serie por variedad.
- `tests/test_app.R`: el premio, el respaldo y la tabla.
- README y la pestaña de metodología.
- No obliga a re-descargar datos ni a re-entrenar el modelo.
