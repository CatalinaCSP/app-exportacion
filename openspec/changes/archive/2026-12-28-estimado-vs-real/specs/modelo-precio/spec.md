## ADDED Requirements

### Requirement: Historial de estimaciones
El resumen de la validación realista SHALL incluir, por especie-mercado-mes, la estimación del plazo «mes actual y siguiente» (valor central, rango y valor final). El rango de cada estimación SHALL calibrarse solo con los resultados de meses anteriores a su origen, y MUST NOT incluir orígenes con menos de 12 orígenes previos con resultados conocidos.

#### Scenario: Calibración sin mirar el futuro
- **WHEN** se calcula el rango de una estimación hecha en septiembre de 2024
- **THEN** los factores de calibración salen solo de estimaciones de meses anteriores a septiembre de 2024

#### Scenario: Una estimación por mes
- **WHEN** se arma el historial
- **THEN** cada especie-mercado-mes aparece una sola vez
