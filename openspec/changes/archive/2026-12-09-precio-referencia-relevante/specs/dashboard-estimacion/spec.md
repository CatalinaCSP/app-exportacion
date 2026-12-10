## ADDED Requirements

### Requirement: Escenario coherente con el pronóstico
El escenario de un mes futuro SHALL estimarse con la historia observada más los meses ya pronosticados antes de él, de modo que con el volumen por defecto coincida con el pronóstico de temporada de ese mes.

#### Scenario: Mes en temporada con volumen por defecto
- **WHEN** el usuario elige enero 2027 para cereza a China y deja el volumen por defecto
- **THEN** la mediana y el rango del escenario son iguales a los del pronóstico de enero 2027

### Requirement: Origen del precio de referencia
La tabla de datos de la estimación SHALL indicar el mes del último precio de referencia, si ese mes es pronosticado, y explicar que se ignoran los envíos marginales.

#### Scenario: Referencia pronosticada
- **WHEN** el mes elegido es posterior al primer mes pronosticado
- **THEN** el último precio de referencia muestra el mes anterior con la marca "pronosticado"
