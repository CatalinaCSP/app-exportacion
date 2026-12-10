## ADDED Requirements

### Requirement: Pronósticos precalculados
El sistema SHALL calcular el pronóstico de temporada de todas las combinaciones especie-mercado de una vez y guardarlo junto al modelo, con los mismos valores que el cálculo por combinación.

#### Scenario: Actualización completa
- **WHEN** se ejecuta el entrenamiento del modelo
- **THEN** se guardan también los pronósticos de todas las combinaciones

#### Scenario: Pronósticos desactualizados
- **WHEN** la app inicia y los pronósticos guardados no existen o son más antiguos que el dataset o el modelo
- **THEN** se recalculan una vez, se guardan y se usan los nuevos

#### Scenario: Mismos valores
- **WHEN** se compara el pronóstico precalculado de una combinación con el calculado solo para ella
- **THEN** los cuantiles P10, P50 y P90 son iguales
