## Context

El dashboard pronostica hasta 15 meses encadenando medianas y suponiendo el volumen (mediana de 3 años). Aduanas publica con ~2 meses de atraso.

## Decisions

- **Validación por orígenes múltiples** (cada 2 meses desde oct 2023, horizonte 12, 300 árboles) en vez de un solo período de prueba: mide el uso real y da muestras suficientes por horizonte.
- **Horizontes expresados desde hoy** (atraso de Aduanas = 2 meses): "mes ya ocurrido", "mes actual y siguiente", "2 a 4", "5 a 10".
- **Calibración tipo conformal**: factor = cuantil 80% de cuánto habría que ensanchar el rango para incluir el precio real; por especie-mercado con ≥40 casos, si no especie, si no global; mínimo 1. Se aplica en `predecir_escenario`, así escenario y pronóstico quedan coherentes; la mediana no cambia.
- **Aviso por error alto con umbral relativo** (1,3 × error general del mes actual y siguiente), estable entre re-entrenamientos.
- **Año Nuevo Chino descartado**: con ~10 temporadas el bosque usa la fecha para distinguir años y empeora.

## Métricas del modelo

| Plazo (desde hoy) | Modelo | Precio año anterior | Último precio | Modelo gana |
|---|---|---|---|---|
| Mes ya ocurrido, sin publicar | 6,7% | 10,1% | 7,9% | 59% |
| Mes actual y siguiente | 8,5% | 9,8% | 13,1% | 52% |
| 2 a 4 meses | 9,5% | 9,6% | 15,1% | 46% |
| 5 a 10 meses | 9,2% | 9,5% | 12,2% | 47% |

MAPE ponderado por volumen, 6.959 pronósticos. Cobertura P10–P90 fuera de muestra (calibrada con la primera mitad de orígenes, evaluada en la segunda): 81% sin calibrar → 84% calibrada. Cereza a China queda en 26% en 2025–26 con o sin calibración: la caída de precios de esa temporada no tenía precedente.

Año Nuevo Chino (misma validación): cereza China 12,7% → 14,0%, ciruela China 17,5% → 18,3%; mejora en 3 de 14 orígenes. Descartado.

## Risks / Trade-offs

- Rangos más anchos en las combinaciones volátiles: menos precisos pero honestos.
- La calibración usa los mismos orígenes que reporta la pestaña Modelo; la cobertura que se publica es la fuera de muestra.
