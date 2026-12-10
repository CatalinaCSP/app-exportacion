## Why

Un mes se consideraba "en temporada" si hubo envíos ese mes en dos años distintos, aunque fueran unas pocas toneladas. Así, cereza a China tenía pronóstico de abril a julio (envíos de 40–90 t frente a 250.000 t en enero), con bandas muy anchas y sin aviso de baja confiabilidad.

## What Changes

- Un mes cuenta como "en temporada" solo si fue **relevante** (al menos `LIMPIEZA$frac_relevante` = 1% del mayor mes de los 12 anteriores) en al menos dos años distintos. Es el mismo criterio que ya usa el precio de referencia.
- Esos meses dejan de pronosticarse y en el selector se marcan "fuera de temporada", con aviso.
- No requiere re-descarga ni re-entrenamiento; sí regenerar `models/pronosticos.rds`.

## Capabilities

### Modified Capabilities
- `modelo-precio`: criterio de "en temporada" en los valores por defecto del escenario.

## Impact

- `R/modelo.R` (`valores_defecto`), aviso en `modules/mod_prediccion.R`, `tests/test_app.R`.
- De 594 combinaciones especie-mercado-mes en temporada quedan 548 (salen 46, no entra ninguna). El pronóstico pasa de 725 a 668 filas; las que quedan cambian a lo más −6% (mediana 0%).
