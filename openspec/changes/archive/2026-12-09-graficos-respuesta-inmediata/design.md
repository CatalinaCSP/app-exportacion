# Design

## Context

Ver proposal.md – Why. Mediciones previas: pronóstico de una especie-mercado 2,3–4,9 s; estimación de un escenario 0,17 s; cada llamado al modelo cuesta casi lo mismo con 1 o con 100 filas.

## Goals / Non-Goals

**Goals:** respuesta visual inmediata al cambiar selección o filtros; mismos números que hoy.

**Non-Goals:** cambiar el modelo, sus variables o el método del pronóstico; acelerar una predicción individual (~0,17 s); la tabla del Histórico.

## Decisions

1. **Trazos fijos + `plotlyProxy`/`restyle`.** Cada gráfico se dibuja vacío con un trazo fijo por serie (en Histórico, uno por mercado en el orden de `COLORES_MERCADO`; en Estimación: observado, banda, mediana, escenario). Un observador envía en un solo `restyle` los datos, colores y visibilidad de todos los trazos: un único redibujo en el navegador. Alternativa descartada: `Plotly.react` con la figura completa — obliga a construir la figura en R en cada cambio, que es justo el costo a evitar.
2. **Señal "gráfico listo".** Con `htmlwidgets::onRender` el gráfico avisa a Shiny (`input$<id>_listo`) cuando existe en el navegador. Los observadores esperan esa señal, así no se pierden actualizaciones enviadas antes de que el gráfico exista (p. ej. pestañas ocultas) y el primer llenado ocurre apenas aparece.
3. **Banda P10–P90 como polígono.** `add_ribbons` arma un polígono que no se puede actualizar por `restyle`; se arma en R (`fill = "toself"`), un tramo por racha de meses consecutivos, separados por vacíos.
4. **Pronóstico en lote.** Se recorre el horizonte mes a mes; en cada mes se arman los escenarios de todas las combinaciones en temporada y se predicen en un solo llamado. Mantiene la recursión (la mediana de un mes es el último precio del siguiente), por lo que da los mismos resultados que el cálculo por combinación. `pronosticar_temporada()` pasa a usar esta misma función.
5. **Caché en archivo.** `models/pronosticos.rds`, invalidado por fecha de modificación frente a dataset y modelo. Calcularlo al iniciar cada proceso costaría segundos de arranque.

6. **Espera sobre parámetros + caché.** `debounce()` de Shiny evalúa de inmediato la expresión que envuelve y solo retrasa la notificación; envolver la predicción no evitaba calcularla. Se aplica la espera a una lista barata de parámetros (especie, mercado, mes, kilos) y la predicción depende de ella, con `bindCache()` (caché de la app, compartida entre sesiones).
7. **Selección resuelta en el servidor.** Un `reactiveVal` guarda el mercado vigente (en Histórico, los mercados) y lo fija el observador de especie, con prioridad mayor que los observadores de gráficos. Sin esto, el gráfico mostraba un instante la especie nueva con el mercado anterior.
8. **Envío inmediato y prioridad.** El proxy se envía apenas se llama (`deferUntilFlush = FALSE`) y los observadores de gráficos tienen prioridad 10: el gráfico se actualiza antes de que se recalculen tarjetas y tablas.
9. **Tablas de consulta por sesión.** Mercados por especie y filas por especie-mercado se arman una vez; cada cambio deja de recorrer el histórico con `dplyr` (~60–80 ms por consulta).
10. **Tabla del Histórico sin proxy.** `DT::replaceData` exige procesamiento en el servidor, con el que los botones CSV/Excel solo exportan la página visible. Se deja la tabla como estaba.

Mediciones en Edge sin ventana (cambio de especie en Estimación): el gráfico pasaba de 0,7–1,5 s a ~70–230 ms y todo quedaba listo en ~0,5 s más la espera de 250 ms, frente a varios segundos antes por el pronóstico. En Histórico, ~130–380 ms.

## Risks / Trade-offs

- [Cambios rápidos en cascada (especie → mercado) envían dos actualizaciones] → son baratas; la segunda deja el estado correcto.
- [Si el usuario oculta un mercado desde la leyenda, una actualización lo vuelve a mostrar] → aceptable.
- [Sin permiso de escritura en `models/`, la caché no se guarda] → se calcula en memoria y se avisa; la app funciona igual.

Comparación con el modelo actual: no aplica, el modelo no cambia. Se verifica que el pronóstico en lote sea idéntico al anterior.
