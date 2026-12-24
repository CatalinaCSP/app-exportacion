# actualizacion-publicacion Specification

## Purpose

TBD - created by archiving change quitar-simulador-y-publicar. Update Purpose after archive.

## Requirements

### Requirement: Actualización mensual desatendida
`scripts/actualizar_todo.R` SHALL descargar los meses nuevos de Aduanas, el Boletín de fruta de ODEPA (valor final por país y meses que Aduanas aún no publica), el dólar y Eurostat. SHALL reconstruir el dataset y re-entrenar solo si cambió la huella de los datos de entrada o si se pasa `--forzar`. La huella cubre los agregados de Aduanas, los CSV de ODEPA del complemento y el contenido de la serie del valor final de ODEPA.

SHALL registrar cada paso en `logs/actualizacion_AAAAMM.log`, junto con los mensajes de las fuentes: origen del dólar, ODEPA (incluidas sus revisiones del valor final), Eurostat y último mes de Aduanas. SHALL terminar con código distinto de cero si un paso falla.

#### Scenario: Sin meses nuevos
- **WHEN** se ejecuta, Aduanas no publicó ningún mes nuevo, ODEPA no adelantó ningún mes y no revisó el valor final
- **THEN** no reconstruye ni re-entrena, y el registro dice que el modelo ya está al día

#### Scenario: Revisión del Banco Central
- **WHEN** el Banco Central revisa su serie de exportaciones de fruta
- **THEN** no se reentrena: esa serie ya no se descarga ni forma parte de la huella

#### Scenario: Revisión de ODEPA
- **WHEN** no hay meses nuevos de Aduanas ni del complemento, pero ODEPA corrigió el valor final de meses pasados más allá de la tolerancia
- **THEN** reconstruye y re-entrena, y el registro dice «Ajuste ODEPA revisado»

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
