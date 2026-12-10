# actualizacion-publicacion Specification

## Purpose

TBD - created by archiving change quitar-simulador-y-publicar. Update Purpose after archive.

## Requirements

### Requirement: Actualización mensual desatendida
`scripts/actualizar_todo.R` SHALL descargar los meses nuevos y el dólar, y SHALL reconstruir el dataset y re-entrenar solo si cambió la huella de los datos de entrada (agregados de Aduanas y CSV de ODEPA) o si se pasa `--forzar`. SHALL registrar cada paso en `logs/actualizacion_AAAAMM.log` y terminar con código distinto de cero si un paso falla.

#### Scenario: Sin meses nuevos
- **WHEN** se ejecuta y Aduanas no publicó ningún mes nuevo
- **THEN** no reconstruye ni re-entrena, y el registro dice que el modelo ya está al día

#### Scenario: Falla de un paso
- **WHEN** un script del flujo lanza un error
- **THEN** el registro guarda el error y el proceso termina con código 1

### Requirement: Publicación reproducible
El proyecto SHALL incluir `renv.lock` con la versión de R y de cada paquete, un script para publicar en shinyapps.io que suba solo los archivos que la app necesita, y un `Dockerfile` basado en la misma versión de R.

#### Scenario: Publicar en shinyapps.io
- **WHEN** se ejecuta `Rscript scripts/publicar_shinyapps.R` con la cuenta configurada
- **THEN** se suben `app.R`, `R/`, `modules/`, `www/`, `dataset.rds`, `modelo.rds` y `pronosticos.rds`, sin datos crudos
