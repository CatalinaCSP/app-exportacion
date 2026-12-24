## MODIFIED Requirements

### Requirement: Precio FOB promedio ponderado
Para cada especie-mercado-mes, el sistema SHALL calcular FOB total, kilos totales, precio FOB/kg como FOB total dividido por kilos, y el porcentaje de kilos vendidos a firme. El precio SHALL guardarse en tres versiones: declarado, final (ajustado con el valor final de ODEPA del mercado) y el que usa el modelo (ver `ajuste-valor-final`).

#### Scenario: Varios países en un mercado
- **WHEN** Europa recibe 100 t a US$ 3/kg y 300 t a US$ 2/kg en un mes
- **THEN** el precio declarado del mercado ese mes es US$ 2,25/kg

#### Scenario: % a firme con varios países
- **WHEN** un mercado-mes reúne varios países con datos de Aduanas
- **THEN** el % a firme es la suma de kilos a firme dividida por los kilos con modalidad conocida, entre 0 y 1, nunca vacío
