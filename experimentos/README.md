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

Desde el ajuste con ODEPA por mercado, el error se mide contra el **valor final de cada
mercado** (antes, contra el valor final nacional del Banco Central). Las cifras de las dos
varas no se comparan entre sí.

Contra el valor final de ODEPA por mercado ([ajuste_odepa_pais.R](ajuste_odepa_pais.R)):

| Prueba | Error | Resultado |
|---|---|---|
| Modelo anterior (factor nacional del Banco Central en kiwi, manzana, pera y palta) | 17,98% (año anterior 19,75%; cobertura 80,2%) | referencia con la vara nueva |
| Factor del mercado (ODEPA) en esas 4 especies | 17,78%; palta 21,3% → 18,2%; cobertura 79,6% | — |
| Factor del mercado en las 11 especies | 18,52%; cereza 25% → 32%, arándano y limón peor; mandarina 19,9% → 16,8% | descartado |
| Además la uva aprende del valor final | 17,49% → 17,44%; uva 21,2% → 21,1%; cobertura 80,5% → 79,5%. El sesgo del valor central en uva pasa de −12% a +6% | descartado ([entrena_final_uva.R](entrena_final_uva.R)) |
| Además la ciruela aprende del valor final | 17,49% → 17,46%; ciruela 19,1% → 18,4%; cobertura 80,4%. El sesgo en ciruela pasa de −11% a +5% | descartado ([entrena_final_ciruela.R](entrena_final_ciruela.R)) |
| **Factor del mercado en esas 4 + mandarina y durazno** | **17,53%**; palta 18,1%, mandarina 16,9%; cobertura 80,0% | **incorporado** (modelo actual) |

Contra el valor final nacional del Banco Central (hasta dic-2026):

| Prueba | Error | Resultado |
|---|---|---|
| Modelo de entonces (23 mercados, valor central suavizado) | 14,7% (año anterior: 16,3%; cobertura 81%) | referencia |
| Valor central = promedio de cuantiles 40/50/60 | igual que la mediana | **incorporado** (ya no copia el precio del año anterior) |
| Mercados por país (23) en vez de regiones (11) | 14,0% → 14,7% | **incorporado** (misma ventaja sobre el año anterior) |
| Días al Año Nuevo Chino | cereza 24,0% → 24,2% | descartado |
| Volumen supuesto: tendencia o último año en vez de mediana de 3 años | 14,1% vs 14,0% | descartado |
| Volumen de la competencia en la UE (Eurostat, m-12) | 14,66% → 14,69%; Europa 13,8% → 13,9% | descartado |
| Ídem + crecimiento de la competencia | 14,66% → 14,60%; Europa 13,8% → 13,9% | descartado |
| Variación interanual del último precio (último precio / el de un año antes) | 14,67% → 14,68%; cobertura 80,6% → 80,7% | descartado ([variable_variacion_interanual.R](variable_variacion_interanual.R)) |
| Ancho mínimo del rango antes de calibrar: 20% de la mediana en vez de 5% (`RANGO_PISO`) | error igual (no cambia la mediana); cobertura fuera de muestra ponderada por kilos 75,0% → 79,6%; meses «muy inciertos» 5,0% → 2,6%; cereza a China ene-2027 US$ 3,53–13,51 → 3,37–8,21 | **incorporado** (dic-2026, contra el valor final por mercado) |
| 300 árboles en vez de 500, guardado con xz | la validación usa los mismos 300 | **incorporado** (modelo de 52 a 14 MB, carga en ~1 s) |

Las variantes anteriores al ajuste con ODEPA redefinen funciones del código de entonces
(`AJUSTE_BCCH`, el factor nacional): para repetirlas hay que adaptarlas. Igual
[ajuste_odepa_pais.R](ajuste_odepa_pais.R), que quedó como registro: su modo C es lo que hoy
hace `factores_odepa()` en R/dataset.R (se comprobó que da exactamente lo mismo).

Pendientes posibles:

- La cereza sigue siendo lo que más falla (25%): su valor final cambia mucho de un año a otro
  y aprender de él empeora (25% → 32%).
- Competencia en EE.UU. (API del Census, pide una clave gratuita).
- Datos semanales (se decidió no hacerlos en la etapa 5 de la auditoría).
