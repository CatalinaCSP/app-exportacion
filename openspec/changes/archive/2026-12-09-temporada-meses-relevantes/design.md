## Context

`valores_defecto()` decide si un mes está en temporada; de eso dependen la lista de meses del dashboard, el aviso y qué meses entran al pronóstico recursivo.

## Decisions

- **Reusar `meses_relevantes()` con el mismo umbral** en vez de un umbral propio: un solo parámetro (`frac_relevante`) define qué es un envío marginal en todo el sistema. Con `frac_relevante = 0` se recupera el criterio anterior.
- **Se mantiene "al menos dos años distintos"**, ahora contando solo años en que ese mes fue relevante.

## Métricas del modelo

El modelo no cambia (MAPE_pond y cobertura P10–P90 iguales); solo cambia qué meses se pronostican. Los meses que salen son de volumen marginal (mediana ≤ 100 t), con peso despreciable en MAPE_pond.

## Risks / Trade-offs

- `cargar_pronosticos()` invalida el caché solo por fecha de dataset y modelo, no por cambios de código: tras este cambio hay que regenerar `models/pronosticos.rds` a mano (hecho) o correr `scripts/04_entrenar_modelo.R`.
