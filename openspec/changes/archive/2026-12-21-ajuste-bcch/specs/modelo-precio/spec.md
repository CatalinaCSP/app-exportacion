## MODIFIED Requirements

### Requirement: Validación realista
El sistema SHALL validar el modelo simulando el uso del dashboard: desde orígenes cada 2 meses desde julio de 2017, entrenar solo con los datos disponibles a esa fecha y pronosticar 12 meses con volumen supuesto y pronóstico recursivo, comparando con el valor final (`fob_kg_final`) y con el valor final del mismo mes del año anterior y el último conocido. En cada origen, los últimos `AJUSTE_BCCH$meses_provisorio` meses MUST usar el factor típico conocido en ese momento, no el factor real. Los resultados MUST guardarse con el modelo, expresados por plazo desde hoy (considerando el atraso de Aduanas).

#### Scenario: Cifras por plazo
- **WHEN** termina el entrenamiento
- **THEN** el modelo guarda el error por plazo de los tres métodos contra el valor final, el error típico por especie-mercado y la cobertura del rango fuera de muestra

#### Scenario: Sin información futura
- **WHEN** se valida desde febrero de 2025
- **THEN** el precio de la cereza en febrero de 2025 que ve el modelo usa el factor típico de febrero y no el real (0,711)

### Requirement: Rangos calibrados
El sistema SHALL ensanchar cada lado del rango P10–P90 con su propio factor, calculado a partir de la validación realista para que ~10% de los valores finales quede bajo P10 y ~10% sobre P90, por especie-mercado, especie o global según los datos disponibles. Cada lado SHALL partir de un ancho mínimo de 5% de la mediana. Los factores MUST ser al menos 1 y MUST NOT cambiar la mediana.

#### Scenario: Combinación volátil
- **WHEN** se estima cereza a China
- **THEN** el rango es más ancho que el del modelo sin calibrar y la mediana es la misma

#### Scenario: Rango del modelo casi nulo hacia un lado
- **WHEN** el P10 del modelo sin calibrar es casi igual a la mediana
- **THEN** ese lado se ensancha a partir del 5% de la mediana y el otro lado no se deforma
