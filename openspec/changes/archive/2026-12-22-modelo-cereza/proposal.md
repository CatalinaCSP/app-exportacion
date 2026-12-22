# Proposal

## Why

La etapa 5 del plan proponía tres mejoras al modelo, condicionadas a que la validación realista mostrara una ganancia. Además, varias tarjetas de la portada decían «= igual que» el año anterior: el valor central coincidía exactamente con el precio del mismo mes del año pasado.

## What Changes

- **Valor central suavizado:** el P50 pasa a ser el promedio de los cuantiles 40, 50 y 60 del bosque (`CUANTILES` en `R/modelo.R`). La mediana de un bosque de cuantiles siempre es un precio observado en el entrenamiento: en el 64% de los pronósticos lo era, y en el 4,7% era justo el del mismo mes del año anterior. Con el suavizado esa coincidencia baja a 0,3%, con el mismo error. **Obliga a re-entrenar**, para recalibrar el rango con el valor central nuevo.
- **Año Nuevo Chino: probado y descartado.** Se agregó una variable con los días entre cada mes y el Año Nuevo Chino de su temporada (tabla fija 2014–2032). No mejoró: cereza 24,0% → 24,2%, cereza a China en diciembre–febrero 24,0% → 24,3%. La explicación más probable: la cereza aprende del FOB declarado, que el exportador estima al embarcar y viene suavizado (etapa 0), así que no refleja el alza y la caída alrededor de la fiesta.
- **Datos semanales: no se hacen.** El plan los condicionaba a que el Año Nuevo Chino funcionara, y por la misma razón no ayudarían.
- **Competencia: fuente encontrada, sin implementar.** Eurostat (Comext, conjunto DS-045409) publica sin clave las importaciones mensuales de la Unión Europea por país de origen y código arancelario, con valor en euros y toneladas. Por ejemplo, arándano a Países Bajos en diciembre de 2025: Perú 17.187 t a 5,57 €/kg, Sudáfrica 3.647 t a 5,11 €/kg, Chile 4.512 t a 4,45 €/kg. Para Estados Unidos, la API de comercio exterior del Census pide una clave gratuita. Queda como propuesta: mostrar la competencia en Europa y probar su volumen como variable del modelo.

## Validación

Validación realista desde julio de 2017, contra el valor final, de mes actual en adelante (mismos datos de la etapa 4):

| Variante | Error | Cereza | Cereza China dic–feb | Valor central = año anterior |
|---|---|---|---|---|
| Actual | 14,67% | 24,0% | 24,0% | 4,7% |
| Año Nuevo Chino | 14,74% | 24,2% | 24,3% | 4,0% |
| Valor central suavizado | 14,66% | 24,1% | 24,1% | 0,3% |

Cobertura del rango calibrado: 81% en las tres.

## Capabilities

### Modified Capabilities
- `modelo-precio`: valor central suavizado.

## Impact

- `R/modelo.R`, `tests/test_app.R`, `README.md`.
- Datos y modelos: `models/` (reentrenado).
