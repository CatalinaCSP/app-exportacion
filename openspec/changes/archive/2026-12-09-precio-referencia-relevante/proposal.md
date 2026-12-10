# Proposal

## Why

El modelo toma como "último precio" y "precio de hace 12 meses" cualquier mes con envíos, incluso marginales fuera de temporada (94 t de cereza a China en abril 2026, frente a 250.000 t en enero). Esos meses tienen precios atípicos: para noviembre 2025 el modelo partió de 15,44 US$/kg (65 t) y sobreestimó en 20%. Además, el escenario de un mes futuro saltaba directo desde el último dato real, por lo que no coincidía con el pronóstico de temporada del mismo mes.

## What Changes

- "Último precio" y "precio de hace 12 meses" salen solo de meses relevantes: con al menos 1% del volumen del mayor mes de los 12 anteriores (`LIMPIEZA$frac_relevante`). **Requiere re-entrenar el modelo** (no re-descargar datos).
- El escenario de un mes futuro usa como historia los meses ya pronosticados antes de él; con el volumen por defecto coincide con el pronóstico.
- La tabla "Datos que usa la estimación" indica el mes del precio de referencia (y si es pronosticado), con una nota sobre los envíos marginales.

## Capabilities

### New Capabilities

### Modified Capabilities
- `modelo-precio`: definición de las variables de referencia de precio.
- `dashboard-estimacion`: escenario coherente con el pronóstico y mes del precio de referencia.

## Impact

- `R/config.R`, `R/modelo.R`, `modules/mod_prediccion.R`, `tests/test_app.R`; `models/modelo.rds` y `models/pronosticos.rds` regenerados.
