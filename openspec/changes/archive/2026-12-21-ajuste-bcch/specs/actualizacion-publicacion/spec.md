## MODIFIED Requirements

### Requirement: Actualización mensual desatendida
`scripts/actualizar_todo.R` SHALL descargar los meses nuevos, el dólar y las exportaciones de fruta del Banco Central, y SHALL reconstruir el dataset y re-entrenar solo si cambió la huella de los datos de entrada (agregados de Aduanas, CSV de ODEPA y contenido de la serie del Banco Central) o si se pasa `--forzar`. SHALL registrar cada paso en `logs/actualizacion_AAAAMM.log` y terminar con código distinto de cero si un paso falla.

#### Scenario: Sin meses nuevos
- **WHEN** se ejecuta, Aduanas no publicó ningún mes nuevo y el Banco Central no revisó la serie
- **THEN** no reconstruye ni re-entrena, y el registro dice que el modelo ya está al día

#### Scenario: Revisión del Banco Central
- **WHEN** no hay meses nuevos de Aduanas pero el Banco Central corrigió el valor final de meses pasados más allá de la tolerancia
- **THEN** reconstruye y re-entrena, y el registro dice «Ajuste Banco Central revisado»

#### Scenario: Falla de un paso
- **WHEN** un script del flujo lanza un error
- **THEN** el registro guarda el error y el proceso termina con código 1
