# Proposal

## Why

En algunas especies el valor central queda casi siempre del mismo lado del valor final. En las pruebas desde 2019 (historial de estimaciones, mes actual y siguiente, dic-2026):

| Especie | Bajo el valor final | Mediana | Temporadas con sesgo bajo |
|---|---|---|---|
| Ciruela | 71% | −11% | 6 de 7 |
| Uva de mesa | 69% | −11% | 6 de 8 |
| Kiwi | 72% | −9% | 6 de 8 |

El usuario que negocia con la cifra debe saberlo: en esas especies es más probable que el precio final quede sobre el valor central que bajo él. Corregir el modelo con el valor final en uva o ciruela ya se probó y se descartó (error igual; en uva baja la cobertura), así que se informa en vez de corregir.

## What Changes

- `sesgo_especie(historial)` en `R/validacion.R`: por especie, la mediana de (valor central / valor final − 1) y la fracción de estimaciones bajo el valor final. Marca la especie con sesgo cuando al menos 2 de cada 3 estimaciones quedan del mismo lado y la mediana se aleja 5% o más. Hoy: uva, ciruela y kiwi.
- **Estimación:** en esas especies, el aviso de confiabilidad agrega cuántas de cada 10 estimaciones quedaron bajo (o sobre) el valor final y la mediana.
- **Modelo:** la tabla «Error por especie» agrega la columna «Valor central frente al valor final».
- Se calcula en la app con el historial que ya trae el modelo. **Sin cambios al modelo.**

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `dashboard-estimacion`: se agrega el requisito «Sesgo del valor central».
- `dashboard-modelo`: se agrega el requisito «Sesgo por especie».

## Impact

- `R/validacion.R`, `modules/mod_prediccion.R`, `modules/mod_modelo.R`.
- `tests/test_app.R` y README.
