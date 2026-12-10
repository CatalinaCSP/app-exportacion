## ADDED Requirements

### Requirement: Portada honesta
La portada SHALL presentar el dashboard como precio de referencia con rangos, y sus cifras de desempeño MUST salir de la validación realista (error típico hacia adelante y cobertura del rango fuera de muestra), no de la validación de 1 mes con volumen real.

#### Scenario: Cifras de la portada
- **WHEN** se re-entrena el modelo
- **THEN** las cifras de la portada se actualizan con la nueva validación realista
