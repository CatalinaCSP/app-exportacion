## ADDED Requirements

### Requirement: Confiabilidad de la estimación
La pestaña SHALL mostrar el error típico de la especie-mercado en la validación realista y SHALL avisar cuando ese error supera en 30% al error general, o cuando el mes elegido está a más de un mes de hoy.

#### Scenario: Mercado volátil
- **WHEN** el usuario elige cereza a China
- **THEN** ve el error típico en la tabla de datos y un aviso de que la estimación es menos confiable
