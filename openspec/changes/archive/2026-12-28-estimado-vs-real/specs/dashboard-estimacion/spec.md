## ADDED Requirements

### Requirement: Lo que estimamos vs lo que pasó
La pestaña Estimación SHALL mostrar, para la especie-mercado elegida, un panel «Lo que estimamos vs lo que pasó» con las estimaciones del historial de los últimos 36 meses: rango, valor central y valor final, con los meses en que el valor final cayó fuera del rango marcados de otra forma. El panel SHALL decir cuántas de esas estimaciones tuvieron el valor final dentro del rango y el error típico del valor central.

#### Scenario: Cereza a China
- **WHEN** el usuario elige cereza a China
- **THEN** ve las estimaciones de las últimas temporadas junto al valor final, con enero y febrero de 2026 marcados fuera del rango

### Requirement: Alcance del historial en la pestaña
El panel SHALL decir que son estimaciones de las pruebas (el modelo reentrenado con los datos de cada fecha), no estimaciones publicadas. Con menos de 4 estimaciones SHALL decir que son pocas para juzgar; sin historial para la especie-mercado o sin historial en el modelo, el panel MUST NOT aparecer.

#### Scenario: Pocas estimaciones
- **WHEN** la especie-mercado tiene 2 estimaciones en los últimos 36 meses
- **THEN** el panel lo dice junto al gráfico

#### Scenario: Modelo sin historial
- **WHEN** el modelo guardado no trae historial
- **THEN** no aparece el panel
