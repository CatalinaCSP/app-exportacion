# Proposal

## Why

La API del Banco Central responde en Latin-1 (por ejemplo, "Dólar" en la descripción de la serie), y la lectura de JSON asumía UTF-8: jsonlite fallaba con "invalid bytes in UTF8 string" y el dólar siempre terminaba bajándose de mindicador.cl, aunque hubiera credenciales válidas.

## What Changes

- `leer_json_url()` lee la respuesta como bytes y, si no es UTF-8 válido, la convierte desde Latin-1 antes de parsearla. Las respuestas UTF-8 (mindicador.cl) no cambian.
- No obliga a re-entrenar el modelo. La siguiente descarga del dólar vuelve a pedir el año en curso al Banco Central y reemplaza los días guardados de mindicador.cl (mismos valores, otra fuente).

## Capabilities

### New Capabilities

### Modified Capabilities
- `tipo-cambio`: la fuente principal se lee correctamente aunque responda en Latin-1.

## Impact

- `R/utils_http.R` (`leer_json_url()`).
- `data/raw/bcch/dolar_observado_diario.csv` y `data/processed/tipo_cambio_mensual.csv` pasan a tener al Banco Central como fuente.
