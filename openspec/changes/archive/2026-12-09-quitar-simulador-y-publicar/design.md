## Context

El dashboard aún no está en línea y no se ha elegido dónde publicarlo. Aduanas publica cada mes con unos 2 meses de atraso. La app leía los datos una sola vez, al arrancar, y cachea las predicciones a nivel de app con `bindCache`.

## Goals / Non-Goals

**Goals:**
- Que la app quede al día sola cada mes, sin reiniciarla.
- Poder publicar en shinyapps.io o en un servidor propio con las mismas versiones de R y de los paquetes.
- Que la interfaz no prometa más de lo que el modelo entrega.

**Non-Goals:**
- Elegir el hosting, ni registrar la tarea programada en un servidor.
- Cambiar el modelo.

## Decisions

- **Volumen fijo en el típico.** Probamos cambiar el volumen supuesto entre ×0,5 y ×1,5: el precio estimado se mueve entre 0 y 3%. En los datos reales de cereza a China, la correlación entre el cambio de volumen y el cambio de precio frente al año anterior es −0,13. Por eso el campo se quita, en vez de explicarlo.
- **Recarga por fecha de los archivos.** La `ui` pasa a ser `function(req)`. `cargar_estado()` vuelve a leer `dataset.rds`, `modelo.rds` y `pronosticos.rds` cuando cambia su `mtime`. Si la lectura falla, sigue con el estado anterior. Alternativa descartada: reiniciar el proceso, que depende de cada hosting.
- **Clave de caché con la versión del modelo.** `bindCache(parametros(), ultimo_mes, obj$entrenado)` evita entregar predicciones del modelo anterior después de recargar.
- **Huella de los datos de entrada.** Se compone de los nombres, tamaños y fechas de los agregados de Aduanas y de los CSV de ODEPA, y se guarda en `models/huella_datos.txt`. Si no cambia, no se reentrena, así la tarea puede correr varias veces al mes sin costo. El dólar no entra en la huella: cambia a diario, pero por sí solo no justifica reentrenar.
- **`renv.lock` sin activar renv.** Se genera con `lockfile_create(type = "implicit")`. El proyecto sigue usando la biblioteca del usuario, y el lockfile sirve para `renv::restore()` en Docker o en otro equipo.

## Risks / Trade-offs

- En shinyapps.io el disco no persiste → la actualización se hace localmente y se vuelve a publicar (documentado).
- El `Dockerfile` no se ha probado en un servidor real → queda indicado en el README.
- Una sesión podría ver la `ui` de un estado y el `server` del siguiente si la recarga ocurre justo entre ambas llamadas → el caso es raro y se corrige al recargar la página.
