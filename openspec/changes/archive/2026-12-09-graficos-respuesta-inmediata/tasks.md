# Tasks

## 1. Pronóstico en lote

- [x] 1.1 Agregar `pronosticar_varios()` en `R/modelo.R` (un llamado al modelo por mes) y reescribir `pronosticar_temporada()` sobre ella
- [x] 1.2 Agregar `RUTAS$pronosticos` y `cargar_pronosticos()` con invalidación por fecha
- [x] 1.3 Guardar los pronósticos en `scripts/04_entrenar_modelo.R`
- [x] 1.4 Verificar que el resultado en lote es idéntico al cálculo por combinación

## 2. Gráficos con proxy

- [x] 2.1 Agregar en `R/graficos.R` la señal de gráfico listo y la función que actualiza varios trazos en un solo `restyle`
- [x] 2.2 Estimación: trazos fijos, polígono de la banda, observadores de serie y escenario; usar pronósticos precalculados; quitar esperas
- [x] 2.3 Histórico: trazos fijos por mercado en los tres gráficos y observadores por gráfico
- [x] 2.4 `app.R`: cargar pronósticos y pasarlos al módulo

## 3. Latencia del servidor (hallado al medir)

- [x] 3.1 Espera sobre los parámetros del escenario y caché de predicciones
- [x] 3.2 Mercado(s) vigentes resueltos en el servidor al cambiar la especie, con prioridad sobre los gráficos
- [x] 3.3 Proxy sin esperar el fin del ciclo y observadores de gráficos con prioridad alta
- [x] 3.4 Tablas de consulta por sesión (mercados por especie, filas por especie-mercado)
- [x] 3.5 Precalentar tema, plotly y modelo al iniciar la app

## 4. Verificación

- [x] 4.1 Extender `tests/test_app.R` para ejercitar los observadores de proxy
- [x] 4.2 Correr `Rscript tests/test_app.R`
- [x] 4.3 Probar en navegador (Edge sin ventana): sin errores JS, gráficos sin recrearse, un solo `restyle` de la serie por cambio
