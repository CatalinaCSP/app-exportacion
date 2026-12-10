## MODIFIED Requirements

### Requirement: Gráfico de serie y pronóstico
La pestaña SHALL graficar el precio observado de los últimos 48 meses, el pronóstico de temporada (mediana y banda P10–P90) y el escenario seleccionado con su rango, cortando las líneas en los meses sin envíos.

#### Scenario: Cambio de supuesto
- **WHEN** el usuario cambia solo el volumen
- **THEN** se actualiza la marca del escenario sin redibujar la serie ni el pronóstico

#### Scenario: Cambio de especie o mercado
- **WHEN** el usuario elige otra especie o mercado
- **THEN** el gráfico existente actualiza datos y color sin recrearse y sin recalcular el pronóstico
