## 1. Fuente y factor

- [x] 1.1 `R/fuente_bcch_exportaciones.R`: descarga, tolerancia de revisión y respaldo si la API falla
- [x] 1.2 `factores_bcch()`: factor del mes, de temporada, típico y provisorio, con tope
- [x] 1.3 Panel con precio declarado, final y para entrenar

## 2. Modelo

- [x] 2.1 Validación contra el valor final, sin información futura (`simular_ajuste_en()`)
- [x] 2.2 Comparar todo declarado, todo ajustado y mixto desde 2017; elegir mixto
- [x] 2.3 Rango calibrado por lado; validación desde julio de 2017
- [x] 2.4 `actualizar_todo.R --forzar` y comparación con las métricas anteriores

## 3. App y documentación

- [x] 3.1 Histórico ajustado/declarado; tarjetas, avisos, Modelo y Acerca de
- [x] 3.2 Reentrenar ante revisiones del Banco Central; README y CLAUDE.md

## 4. Verificación

- [x] 4.1 Pruebas del ajuste en `tests/test_app.R`
- [x] 4.2 `Rscript tests/test_app.R` termina con "app ok"
