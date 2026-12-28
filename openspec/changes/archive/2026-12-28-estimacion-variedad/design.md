# Design

## Context

- `leer_variedades_odepa()` entrega kilos, FOB y `provisorio` por especie, variedad, mercado y mes. `cargar_estado()` ya la carga como `e$var`; hoy solo la usa el Histórico.
- En `mod_prediccion_server()`, `escenario()` da el valor central (`p50`, ya mezclado con el año anterior) y el rango de la especie para el mes elegido. `defectos()$sin_estimacion` dice si el mes no se estima.
- La prueba del premio (proposal.md) dio: mismo mes, mercado y 3 años, 5,6% de error en el cociente; sin premio, 6,4%; temporada anterior, 5,5%; nacional solo, 7,5%.

## Goals / Non-Goals

**Goals:**
- Que el productor encuentre su variedad y una cifra de referencia en la misma pantalla de la estimación.

**Non-Goals:**
- Rango, gráfico o pronóstico de temporada por variedad.
- Calibración en el entrenamiento o cambios en `models/`.
- La portada, que sigue por especie.

## Decisions

1. **Premio del mismo mes, del mercado y con 3 años, con respaldo de todos los mercados.** Tiene casi el mismo error que el de la temporada anterior (5,6% contra 5,5%), pero recoge cómo cambia una variedad según la época y se explica en una frase. El respaldo cubre a los mercados chicos.
2. **`premio_variedad(var, especie, mercado, mes)` en `R/fuente_odepa.R`.**
   - Devuelve un `data.frame` con la variedad, el premio y su fuente para todas las variedades de la especie a la vez, porque la tabla las muestra juntas.
   - Toma de `var` los meses del mismo mes del año, entre `mes %m-% months(36)` y antes de `mes`, no provisorios, y calcula el precio de la especie por mercado y mes.
   - Saca el cociente solo donde la variedad tiene al menos `LIMPIEZA$kilos_min_mes`.
   - Calcula la mediana por variedad en el mercado y, para las que no tengan, en el total.
   - Es una función pura y no sabe nada de Shiny.
3. **La tabla es un `tableOutput` simple, no DT.** Son pocas filas, sin descarga ni paginación. Va en el `mainPanel`, después de `tarjetas`, con su nota.
4. **El orden de las filas viene de `var`.** Se usan los kilos de la variedad en el mercado en los 36 meses previos al último mes de la serie, con «Otras variedades» al final, como en el Histórico.
5. **`mod_prediccion_server()` recibe `var = NULL`.** Con `NULL`, con una especie en `SIN_VARIEDAD` o con `sin_estimacion`, la tabla no se muestra. Tampoco se muestra si ninguna variedad tiene premio.

## Risks / Trade-offs

- [El usuario toma el precio de referencia como un pronóstico de la variedad] → La nota dice que es el valor central de la especie × el premio histórico, y que el rango es el de la especie.
- [En uva, «Otras variedades» mezcla las variedades nuevas] → La nota lo dice.
- [Se hereda el sesgo de la especie (uva −12% frente al valor final)] → Igual que la estimación principal. La tabla no lo empeora.

## Migration Plan

1. Implementar, `tests/test_app.R`, publicar y comprobar la tabla en la app en línea.
2. Rollback: revertir el PR. No hay datos ni modelos nuevos.
