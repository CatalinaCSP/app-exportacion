## MODIFIED Requirements

### Requirement: Valores por defecto del escenario
Para una especie-mercado-mes futuro, el sistema SHALL proponer como volumen la mediana de los kilos de ese mes en las últimas tres temporadas (o de toda la historia si no hay), como dólar el último observado, y SHALL considerar el mes "en temporada" solo si ese mes fue relevante (al menos `frac_relevante` del mayor mes de los 12 anteriores) en al menos dos años distintos.

#### Scenario: Mes fuera de temporada
- **WHEN** la especie se exportó a ese mercado en ese mes con volumen relevante solo un año
- **THEN** el mes se marca fuera de temporada

#### Scenario: Envíos marginales recurrentes
- **WHEN** la especie se exportó a ese mercado en ese mes varios años, pero siempre con menos de `frac_relevante` del mayor mes de los 12 anteriores
- **THEN** el mes se marca fuera de temporada y no se pronostica
