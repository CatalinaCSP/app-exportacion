## ADDED Requirements

### Requirement: Calculadora de retorno
La pestaña Estimación SHALL ofrecer una sección plegable «Calcula tu retorno (opcional)», cerrada por defecto, que usa el FOB ingresado o, si está vacío, el valor central estimado. SHALL calcular el retorno por caja = FOB por caja × (1 − comisión) − costos por caja; por kilo exportado = retorno por caja / kilos por caja; y, con el % exportable, por kilo entregado = retorno por kilo exportado × % exportable. Muestra US$ y pesos (último dólar observado).

#### Scenario: Cereza con su liquidación
- **WHEN** el FOB es US$ 4,50/kg, la caja de 5 kg, la comisión 8%, materiales US$ 2,00, packing y frío US$ 1,50 y flete US$ 0,50 por caja, y la fruta exportable 80%
- **THEN** el retorno es US$ 16,70 por caja, US$ 3,34 por kilo exportado y US$ 2,67 por kilo entregado

#### Scenario: FOB vacío
- **WHEN** el usuario no escribe un FOB
- **THEN** la calculadora usa el valor central estimado del mes elegido y lo dice

### Requirement: Alcance de la calculadora de retorno
Las casillas de costos MUST venir vacías, sin valores supuestos. Sin comisión ni costos ingresados, la sección MUST NOT mostrar un retorno y SHALL pedir los números de la liquidación o del contrato. Sin % exportable, MUST NOT mostrar el retorno por kilo entregado. La sección SHALL decir que el FOB de la app es un promedio de todos los calibres y que el resultado no reemplaza la liquidación.

#### Scenario: Sin costos
- **WHEN** el usuario abre la sección y no ingresa costos
- **THEN** no ve un retorno, sino una indicación de ingresar los costos de su liquidación

#### Scenario: Sin % exportable
- **WHEN** el usuario ingresa costos pero no el % exportable
- **THEN** ve el retorno por caja y por kilo exportado, sin el retorno por kilo entregado
