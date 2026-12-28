# Tasks

## 1. Historial

- [x] 1.1 `historial_estimaciones(bt)` en `R/validacion.R`, incluido en `resumen_validacion()`
- [x] 1.2 Agregar el historial a `models/modelo.rds` desde `experimentos/resultados/bt_base.rds` (mismo dataset), sin reentrenar

## 2. Pestaña Estimación

- [x] 2.1 Panel «Lo que estimamos vs lo que pasó»: gráfico de 36 meses y frase de resumen; aviso con menos de 4 estimaciones; oculto sin historial

## 3. Pruebas y cierre

- [x] 3.1 `tests/test_app.R`: calibración solo con lo conocido, una fila por mes, panel con cereza a China, panel sin historial
- [x] 3.2 README y la pestaña de metodología
- [x] 3.3 Correr `Rscript tests/test_app.R`: debe terminar con «app ok»
