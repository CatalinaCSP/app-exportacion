## ADDED Requirements

### Requirement: Validación realista
El sistema SHALL validar el modelo simulando el uso del dashboard: desde varios orígenes del pasado, entrenar solo con los datos disponibles a esa fecha y pronosticar 12 meses con volumen supuesto y pronóstico recursivo, comparando con el precio real y con el precio del mismo mes del año anterior y el último precio conocido. Los resultados MUST guardarse con el modelo, expresados por plazo desde hoy (considerando el atraso de Aduanas).

#### Scenario: Cifras por plazo
- **WHEN** termina el entrenamiento
- **THEN** el modelo guarda el error por plazo de los tres métodos, el error típico por especie-mercado y la cobertura del rango fuera de muestra

### Requirement: Rangos calibrados
El sistema SHALL ensanchar el rango P10–P90 de cada predicción con un factor calculado a partir de la validación realista para que ~80% de los precios reales quede dentro, por especie-mercado, especie o global según los datos disponibles. El factor MUST ser al menos 1 y MUST NOT cambiar la mediana.

#### Scenario: Combinación volátil
- **WHEN** se estima cereza a China
- **THEN** el rango es más ancho que el del modelo sin calibrar y la mediana es la misma
