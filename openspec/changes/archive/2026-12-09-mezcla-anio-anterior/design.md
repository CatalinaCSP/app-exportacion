## Context

La validación realista (18 orígenes, 6.236 estimaciones con precio del año anterior) mostró que el modelo aporta claramente hasta el mes siguiente. Más allá de eso, rinde igual que el precio del año anterior.

## Comparación de alternativas

Error ponderado por volumen (MAPE_pond), mismos orígenes y mismas filas:

| Modelo | Mes ya ocurrido | Mes actual y siguiente | 2–4 meses | 5–10 meses |
|---|---|---|---|---|
| Modelo actual | 6,6% | 8,5% | 9,5% | 9,0% |
| Precio del año anterior | 10,1% | 9,8% | 9,6% | 9,5% |
| Año anterior + tendencia de la temporada | 6,8% | 9,7% | 10,7% | 11,6% |
| **Promedio modelo / año anterior** | 8,0% | 8,8% | **9,3%** | **8,9%** |
| Random forest directo de log(p/p₁₂) | 7,7% | 9,4% | 9,9% | 10,5% |
| Regresión por cuantiles lineal | 8,8% | 9,7% | 9,8% | 9,7% |

## Decisions

- **Mezcla solo desde el plazo 2–4 meses.** En los plazos cortos el modelo solo es mejor, así que ahí no se mezcla.
- **Desplazar todo el rango en lugar de mezclar los cuantiles.** Desplazar conmuta con la calibración (que escala la distancia a la mediana), así que los factores calculados sobre las estimaciones mezcladas se aplican igual en la app.
- **El encadenamiento usa la mediana del modelo.** Así se reproduce exactamente lo evaluado. `p50_modelo` se guarda en los pronósticos para que la estimación de un mes encadene igual que el gráfico.
- **Cobertura P10–P90:** se recalibra con la validación mezclada y se compara con el 84% anterior.

## Risks / Trade-offs

- La mejora es pequeña (≈0,2 puntos de error) → lo principal que gana es la garantía de no ir sistemáticamente peor que la regla simple.
- Ante un quiebre de mercado, el precio del año anterior también falla → no cambia la advertencia existente.
