# Spec Delta

## MODIFIED Requirements

### Requirement: Rangos calibrados
El sistema SHALL ensanchar cada lado del rango P10–P90 con su propio factor, calculado a partir de la validación realista para que ~10% de los valores finales quede bajo P10 y ~10% sobre P90, por especie-mercado, especie o global según los datos disponibles. Cada lado SHALL partir de un ancho mínimo de 20% de la mediana. Los factores MUST ser al menos 1 y MUST NOT cambiar la mediana.

#### Scenario: Combinación volátil
- **WHEN** se estima cereza a China
- **THEN** el rango es más ancho que el del modelo sin calibrar y la mediana es la misma

#### Scenario: Rango del modelo casi nulo hacia un lado
- **WHEN** el P10 del modelo sin calibrar es casi igual a la mediana
- **THEN** ese lado se ensancha a partir del 20% de la mediana y el otro lado no se deforma

#### Scenario: Rango angosto en el mes peak
- **WHEN** el modelo sin calibrar da para la cereza a China en enero un lado alto de 14% de la mediana
- **THEN** ese lado se calibra a partir del 20% de la mediana, y el factor que resulta no deforma los meses de la misma especie-mercado que ya parten anchos
