## MODIFIED Requirements

### Requirement: Gráfico de serie y pronóstico
La pestaña SHALL graficar el precio observado de los últimos 48 meses, el pronóstico de temporada (mediana y banda P10–P90) y el mes seleccionado con su rango, cortando las líneas en los meses sin envíos.

#### Scenario: Cambio de supuesto
- **WHEN** el usuario cambia solo el mes (único supuesto que elige)
- **THEN** se actualiza la marca del mes seleccionado sin redibujar la serie ni el pronóstico

#### Scenario: Cambio de especie o mercado
- **WHEN** el usuario elige otra especie o mercado
- **THEN** el gráfico existente actualiza datos y color sin recrearse y sin recalcular el pronóstico

#### Scenario: Volumen del mes
- **WHEN** se grafica un mes observado o pronosticado
- **THEN** el tamaño del punto es proporcional (en una misma escala) a la raíz del volumen del mes, y al pasar el mouse se ven las toneladas y el % a firme (o las toneladas supuestas en el pronóstico)

#### Scenario: Formato chileno
- **WHEN** el usuario pasa el mouse por un punto o lee los ejes del gráfico
- **THEN** los precios se muestran con coma decimal y punto de miles (p. ej. «US$ 1,17/kg»), los meses en español, y la marca del mes seleccionado indica su rango P10–P90
