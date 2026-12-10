# Tasks

## 1. Estimación e Histórico

- [x] 1.1 Quitar el volumen editable; usar el volumen típico y mostrarlo como dato
- [x] 1.2 Texto de la tarjeta de rango según la validación (cobertura o mercado incierto)
- [x] 1.3 Descarga CSV/Excel con todas las filas filtradas (`server = FALSE`) y nombre por especie

## 2. Marca

- [x] 2.1 `MARCA$contacto` en `R/config.R`; botones y CTA final ocultos sin URL
- [x] 2.2 Revisar el texto del primer servicio de la portada

## 3. Actualización y publicación

- [x] 3.1 `actualizar_todo.R`: huella de datos, `--forzar`, registro en `logs/` y código de error
- [x] 3.2 App: `ui` como función y recarga del estado cuando cambian los archivos
- [x] 3.3 Clave de caché de las predicciones con la versión del modelo
- [x] 3.4 Aviso de datos desactualizados (más de 4 meses)
- [x] 3.5 `renv.lock`, `scripts/publicar_shinyapps.R`, `Dockerfile`, `.dockerignore` y README

## 4. Verificación

- [x] 4.1 Pruebas: sin input de volumen, recarga del estado, aviso de desactualizados
- [x] 4.2 Correr `Rscript tests/test_app.R`
