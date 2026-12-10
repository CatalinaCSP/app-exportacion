# Tasks

## 1. Modelo

- [x] 1.1 Experimento con cuatro alternativas en la validación realista
- [x] 1.2 `MEZCLA` en `R/config.R`; `precios_anio_anterior` y `mezclar_anio_anterior` en `R/modelo.R`
- [x] 1.3 Aplicar la mezcla en `pronosticar_varios` (salida) sin cambiar el encadenamiento
- [x] 1.4 Re-entrenar con `scripts/actualizar_todo.R --forzar` y comparar MAPE_pond y cobertura

## 2. Dashboard

- [x] 2.1 Estimación: misma mezcla, encadenando con `p50_modelo`; fila «Cómo se estima»
- [x] 2.2 Textos de Modelo, Acerca de y README

## 3. Verificación

- [x] 3.1 Prueba: meses mezclados, mediana = promedio, estimación igual al pronóstico
- [x] 3.2 Correr `Rscript tests/test_app.R`
