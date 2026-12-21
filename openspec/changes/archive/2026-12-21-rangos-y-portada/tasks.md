## 1. Qué se muestra

- [x] 1.1 `VISIBLE` en `R/config.R`; `marcar_visibles()` y `rango_incierto()` en `R/modelo.R`
- [x] 1.2 Estimación: meses marginales marcados en la lista y sin estimación; rango «muy incierto»
- [x] 1.3 Gráfico de Estimación sin meses marginales; sin barra ni números si el rango es muy incierto

## 2. Volumen supuesto

- [x] 2.1 Validación realista con tres supuestos: mediana de 3 años, máximo entre mediana y último año, último año con tendencia
- [x] 2.2 Elegir según el error contra el valor final

## 3. Portada

- [x] 3.1 `mes_destacado()`: mes peak de la temporada en curso o la siguiente, nunca un mes pasado
- [x] 3.2 Tarjetas y mini-gráficos sin meses marginales; textos de la portada y README

## 4. Verificación

- [x] 4.1 Pruebas: ninguna tarjeta en un mes pasado o marginal, ningún rango visible con P10 < 0,3 × P50, meses sin estimación en Estimación
- [x] 4.2 `Rscript tests/test_app.R` termina con "app ok"
