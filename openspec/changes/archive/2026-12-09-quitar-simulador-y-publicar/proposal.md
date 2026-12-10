## Why

La revisión del dashboard dejó ocho pendientes antes de ponerlo en línea. El simulador de volumen prometía algo que el modelo no hace: cambiar el volumen mueve el precio entre 0 y 3%. La descarga de la tabla histórica exportaba solo la página visible. Faltaban también una forma de actualizar cada mes sin intervención, versiones fijas de los paquetes y un camino para publicar.

## What Changes

- **BREAKING** Se quita el campo de volumen editable de Estimación. Se usa siempre el volumen típico del mes, que se muestra como dato.
- El texto de la tarjeta de rango sale de la validación: dice cuántos de cada 10 precios reales cayeron en el rango, o avisa si el mercado es más incierto.
- La tabla del Histórico descarga todas las filas filtradas, en CSV o Excel, con un nombre de archivo según la especie.
- Botón de contacto configurable en `MARCA$contacto`; se oculta mientras no haya URL.
- `scripts/actualizar_todo.R` reentrena solo si hay datos nuevos (opción `--forzar`), deja un registro en `logs/` y termina con error si algo falla.
- La app recarga los datos y el modelo cuando cambian los archivos, sin reiniciarse, y avisa si los datos tienen más de 4 meses.
- `renv.lock` con las versiones exactas, `scripts/publicar_shinyapps.R` y un `Dockerfile`.

## Capabilities

### New Capabilities
- `actualizacion-publicacion`: actualización mensual desatendida y publicación reproducible.

### Modified Capabilities
- `dashboard-estimacion`: sin volumen editable; texto del rango basado en la validación.
- `dashboard-historico`: la descarga incluye todas las filas filtradas.
- `dashboard-general`: recarga de datos sin reinicio, aviso de datos desactualizados, contacto configurable y pestaña Inicio.

## Impact

- `modules/mod_prediccion.R`, `modules/mod_historico.R`, `modules/mod_inicio.R`, `app.R`, `R/config.R`, `www/css/estilos.css`.
- `scripts/actualizar_todo.R`, `scripts/publicar_shinyapps.R`, `scripts/00_instalar_paquetes.R`, `renv.lock`, `Dockerfile`, `.dockerignore`, `README.md`.
- No obliga a re-descargar datos ni a re-entrenar el modelo: no cambian ni las variables ni la calibración. La primera ejecución del nuevo `actualizar_todo.R` re-entrena una vez, porque todavía no existe la huella de los datos.
