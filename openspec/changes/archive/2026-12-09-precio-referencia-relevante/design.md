# Design

## Context

Ver proposal.md – Why.

## Decisions

1. **Umbral relativo y solo hacia atrás.** Un mes es relevante si tiene al menos `frac` del mayor mes de la misma especie-mercado en los 12 meses anteriores (incluido el propio). Un umbral absoluto (p. ej. 200 t) no sirve para combinaciones chicas; mirar solo hacia atrás evita usar información futura al entrenar.
2. **Elección de `frac` por validación.** Se comparó 0, 0,5%, 1%, 2%, 5% y 10% en tres orígenes de validación (prueba de 12 meses terminando en oct 2026, oct 2025 y oct 2024), sobre las mismas filas de prueba (1.437):

   | frac | MAPE pond. | MAPE | MAPE ≥1.000 t | Cobertura |
   |---|---|---|---|---|
   | 0 | 7,58 | 12,36 | 7,79 | 89,6 |
   | 1% | 7,43 | 12,33 | 7,76 | 89,2 |
   | 2% | 7,60 | 12,53 | 7,92 | 88,6 |
   | 5% | 7,74 | 12,78 | 7,90 | 88,8 |

   1% mejora levemente todas las métricas de error y corrige los casos patológicos (cereza a China nov 2025: 6,74 → 6,20, real 5,63). Umbrales mayores empeoran.
3. **Escenario sobre la cadena del pronóstico.** El escenario agrega a la historia los meses pronosticados anteriores a su mes, como hace el pronóstico recursivo. Alternativa descartada: mantener el salto desde el último dato real, que produce combinaciones casi ausentes en el entrenamiento (p. ej. enero con 11 meses desde el último precio) y rangos muy anchos.

## Risks / Trade-offs

- [Métricas globales casi iguales] → el beneficio es robustez en casos puntuales; la pestaña Modelo muestra MAPE ponderado 8,667% → 8,663%.
- [Algunos pronósticos fuera de temporada cambian ±20%] → son meses de poco volumen y alta incertidumbre; el 80% de los pronósticos cambia menos de ±3%.
- Volver atrás: `frac_relevante = 0` en `R/config.R` y re-entrenar.
