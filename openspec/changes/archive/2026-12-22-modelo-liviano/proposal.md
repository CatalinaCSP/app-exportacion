# Proposal

## Why

Con los 23 mercados de la etapa 4, `models/modelo.rds` pasó de ~20 a ~51 MB, cerca del límite en que GitHub advierte. Además, el modelo final tenía 500 árboles y la validación realista, que da las cifras del dashboard, 300.

## What Changes

- `NUM_ARBOLES <- 300` en `R/modelo.R`, usado por el modelo final y por la validación.
- `models/modelo.rds` se guarda con compresión xz.
- Resultado: 13,9 MB (antes 51,6 MB). Carga en ~1 s; bzip2 tardaba 5,8 s y se descartó. El valor central cambió en promedio 0,4% (ponderado por volumen) al pasar de 500 a 300 árboles; error (14,7%) y cobertura (81%) iguales.
- **Obliga a re-entrenar.** La historia de git conserva las versiones anteriores del archivo; no se reescribe.

## Capabilities

### Modified Capabilities
- `modelo-precio`: mismo número de árboles en el modelo y la validación; compresión xz.

## Impact

- `R/modelo.R`, `R/validacion.R`, `scripts/04_entrenar_modelo.R`, `models/`.
