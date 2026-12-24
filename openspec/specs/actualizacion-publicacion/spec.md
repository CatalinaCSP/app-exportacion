# actualizacion-publicacion Specification

## Purpose

TBD - created by archiving change quitar-simulador-y-publicar. Update Purpose after archive.

## Requirements

### Requirement: Actualización mensual desatendida
`scripts/actualizar_todo.R` SHALL descargar los meses nuevos de Aduanas, los meses del Boletín de fruta de ODEPA que Aduanas aún no publica, el dólar y las exportaciones de fruta del Banco Central, y SHALL reconstruir el dataset y re-entrenar solo si cambió la huella de los datos de entrada (agregados de Aduanas, CSV de ODEPA y contenido de la serie del Banco Central) o si se pasa `--forzar`. SHALL registrar cada paso en `logs/actualizacion_AAAAMM.log`, junto con los mensajes de las fuentes (origen del dólar, ODEPA, revisiones del Banco Central, Eurostat, último mes de Aduanas), y terminar con código distinto de cero si un paso falla.

#### Scenario: Sin meses nuevos
- **WHEN** se ejecuta, Aduanas no publicó ningún mes nuevo, ODEPA no adelantó ningún mes y el Banco Central no revisó la serie
- **THEN** no reconstruye ni re-entrena, y el registro dice que el modelo ya está al día

#### Scenario: Revisión del Banco Central
- **WHEN** no hay meses nuevos de Aduanas pero el Banco Central corrigió el valor final de meses pasados más allá de la tolerancia
- **THEN** reconstruye y re-entrena, y el registro dice «Ajuste Banco Central revisado»

#### Scenario: Mes adelantado por ODEPA
- **WHEN** el Boletín de fruta trae un mes que Aduanas aún no publica
- **THEN** reconstruye y re-entrena con ese mes, y vuelve a hacerlo cuando Aduanas lo publique

#### Scenario: Mensajes de las fuentes
- **WHEN** el dólar se obtiene de la API del Banco Central y ODEPA no responde
- **THEN** el registro incluye «Tipo de cambio: API Banco Central» y «ODEPA no disponible» con el motivo

#### Scenario: Falla de un paso
- **WHEN** un script del flujo lanza un error
- **THEN** el registro guarda el error y el proceso termina con código 1

### Requirement: Publicación reproducible
El proyecto SHALL incluir `renv.lock` con la versión de R y de cada paquete, un script para publicar en shinyapps.io que suba solo los archivos que la app necesita, y un `Dockerfile` basado en la misma versión de R.

#### Scenario: Publicar en shinyapps.io
- **WHEN** se ejecuta `Rscript scripts/publicar_shinyapps.R` con la cuenta configurada
- **THEN** se suben `app.R`, `R/`, `modules/`, `www/`, `dataset.rds`, `modelo.rds` y `pronosticos.rds`, sin datos crudos
