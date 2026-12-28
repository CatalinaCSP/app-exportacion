## ADDED Requirements

### Requirement: Precio por caja en Inicio
Cada tarjeta de fruta de Inicio con estimación SHALL mostrar, bajo el precio por kilo, el valor central × kilos de la caja típica de la especie (`CAJA_KG`). Las tarjetas fuera de temporada MUST NOT mostrarlo.

#### Scenario: Tarjeta de cereza
- **WHEN** la tarjeta de cereza a China tiene un valor central de US$ 4,50/kg
- **THEN** muestra también «≈ US$ 22,50 por caja de 5 kg»

#### Scenario: Fuera de temporada
- **WHEN** una tarjeta está fuera de temporada
- **THEN** no muestra precio por caja
