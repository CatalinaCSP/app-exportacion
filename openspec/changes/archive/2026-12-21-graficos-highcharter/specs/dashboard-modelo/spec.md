## MODIFIED Requirements

### Requirement: Detalle
La pestaña SHALL mostrar el error por plazo desde hoy del modelo y de los dos métodos simples con el porcentaje de casos en que gana el modelo, el gráfico de precio real contra estimado para el mes actual y siguiente, la importancia de cada variable con nombres legibles y el error por especie.

#### Scenario: Nombres legibles
- **WHEN** se muestra la importancia de variables
- **THEN** cada variable aparece con su nombre en español (p. ej. "Precio mismo mes año anterior")

#### Scenario: Todas las estimaciones en el gráfico
- **WHEN** la validación tiene más de mil estimaciones del mes actual y siguiente
- **THEN** el gráfico de precio real contra estimado muestra todas, y al pasar el mouse por un punto se ven la especie, el mercado, el mes y ambos precios en formato chileno
