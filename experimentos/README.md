# Experimentos con el modelo

Antes de cambiar el modelo (una variable nueva, otro valor central, otros parámetros), se
prueba con la **validación realista** contra el modelo actual, y solo se incorpora si baja el
error. Cada corrida tarda unos 25–30 minutos; se pueden correr dos en paralelo.

```sh
Rscript experimentos/validar.R base                                    # referencia: código actual
Rscript experimentos/validar.R compA experimentos/variable_competencia_ue.R
Rscript experimentos/comparar.R base compA
```

- `validar.R` guarda el resultado crudo en `experimentos/resultados/` (no va a git).
- Una variante es un script que, cargado después de `R/`, redefine funciones o
  `VARIABLES_BASE`. Ejemplo: [variable_competencia_ue.R](variable_competencia_ue.R).
  Si la variable usa datos externos, en cada origen solo debe ver lo publicado hasta esa fecha
  (ahí se hace envolviendo `simular_ajuste_en`).
- Los resultados no van a git (pesan y dependen de los datos). Cada uno guarda una **huella**:
  el `dataset.rds` y los archivos del modelo (`ARCHIVOS_MODELO` en
  [R/validacion.R](../R/validacion.R)) con que se calculó. `comparar.R` se detiene y dice qué
  comando correr si falta un resultado o si su huella no coincide con los datos y el código
  actuales (en otro equipo, después de una actualización con datos nuevos o de un cambio en
  el modelo).
- La referencia `base` se renueva sola cada vez que se reentrena el modelo
  (`scripts/04_entrenar_modelo.R` la guarda). Si falta, `validar.R base` o
  `actualizar_todo.R --forzar` la vuelven a crear.

Criterio: se incorpora si baja el error total (la columna `error`) sin empeorar la cobertura
(~80%). Diferencias de ±0,1 punto son ruido.

## Resultados (dic-2026, datos hasta 2026-10)

| Prueba | Error | Resultado |
|---|---|---|
| Modelo actual (23 mercados, valor central suavizado) | 14,7% (año anterior: 16,3%; cobertura 81%) | referencia |
| Valor central = promedio de cuantiles 40/50/60 | igual que la mediana | **incorporado** (ya no copia el precio del año anterior) |
| Mercados por país (23) en vez de regiones (11) | 14,0% → 14,7% | **incorporado** (misma ventaja sobre el año anterior) |
| Días al Año Nuevo Chino | cereza 24,0% → 24,2% | descartado |
| Volumen supuesto: tendencia o último año en vez de mediana de 3 años | 14,1% vs 14,0% | descartado |
| Volumen de la competencia en la UE (Eurostat, m-12) | 14,66% → 14,69%; Europa 13,8% → 13,9% | descartado |
| Ídem + crecimiento de la competencia | 14,66% → 14,60%; Europa 13,8% → 13,9% | descartado |
| Variación interanual del último precio (último precio / el de un año antes) | 14,67% → 14,68%; cobertura 80,6% → 80,7% | descartado ([variable_variacion_interanual.R](variable_variacion_interanual.R)) |
| 300 árboles en vez de 500, guardado con xz | la validación usa los mismos 300 | **incorporado** (modelo de 52 a 14 MB, carga en ~1 s) |

Pendientes posibles:

- **Ajustar con el valor final de ODEPA por país** (la idea más prometedora, dic-2026). Hoy el
  valor final viene del Banco Central, que es nacional por especie: un mismo factor para todos
  los mercados, y nada para durazno, mandarina y limón. El Excel del Boletín de fruta de ODEPA
  trae, en los meses con más de ~6 meses, el FOB final por especie, país y mes (cereza ene-2025:
  ODEPA US$ 1.529 millones, Banco Central 1.539, declarado 1.896; los kilos son los mismos de
  Aduanas). Probarlo cambia también contra qué se mide el error, así que hay que recalcular la
  referencia con la nueva medida antes de comparar.
- Competencia en EE.UU. (API del Census, pide una clave gratuita).
- Datos semanales (se decidió no hacerlos en la etapa 5 de la auditoría).
