## ADDED Requirements

### Requirement: Precio por caja
La pestaña Estimación SHALL tener un campo «Kilos por caja» que toma el formato típico de la especie (`CAJA_KG`) cada vez que se elige una especie y que el usuario puede cambiar. Cuando el mes tiene estimación, la tarjeta del precio estimado SHALL mostrar además el valor central × kilos por caja, y la tarjeta del rango el rango × kilos por caja, salvo que el rango sea «Muy incierto».

#### Scenario: Cereza con la caja típica
- **WHEN** el usuario elige cereza (caja típica de 5 kg) y un mes con valor central de US$ 4,50/kg y rango US$ 3,30–8,00/kg
- **THEN** la tarjeta del precio muestra «US$ 22,50 por caja de 5 kg» y la del rango «US$ 16,50–40,00 por caja»

#### Scenario: Otro peso de caja
- **WHEN** el usuario cambia los kilos por caja a 2,5
- **THEN** la tarjeta del precio muestra «US$ 11,25 por caja de 2,5 kg»

### Requirement: Alcance del precio por caja
La pestaña SHALL decir que el peso es un formato de referencia y que el precio que se estima es por kilo neto. Si el campo «Kilos por caja» queda vacío o no es mayor que cero, MUST NOT mostrarse el equivalente por caja.

#### Scenario: Campo vacío
- **WHEN** el usuario borra los kilos por caja
- **THEN** las tarjetas muestran solo el precio por kilo
