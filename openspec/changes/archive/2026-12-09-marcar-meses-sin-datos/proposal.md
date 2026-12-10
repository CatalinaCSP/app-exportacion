# Proposal

## Why

La lista "Mes a estimar" parte en el mes siguiente al último dato publicado por Aduanas, que publica con ~1 mes de atraso. Por eso ofrece meses que ya pasaron (p. ej. noviembre 2026 en diciembre 2026) sin explicar por qué, y parece un error.

## What Changes

- Los meses ya transcurridos sin datos publicados se marcan en la lista: "nov 2026 (ya pasó, sin datos publicados)".
- Bajo el selector se indica hasta qué mes hay datos de Aduanas.
- No obliga a re-descargar datos ni a re-entrenar el modelo.

## Capabilities

### New Capabilities

### Modified Capabilities
- `dashboard-estimacion`: la selección del mes marca los meses pasados sin datos e informa el último mes con datos.

## Impact

- `modules/mod_prediccion.R` (etiquetas del selector y nota).
