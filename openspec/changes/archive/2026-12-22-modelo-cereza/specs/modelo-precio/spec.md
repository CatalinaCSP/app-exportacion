## MODIFIED Requirements

### Requirement: Estimación por cuantiles
El modelo SHALL entregar para cada escenario un rango P10–P90 y un valor central del precio FOB/kg, usando especie, mercado, mes del año, último precio observado, meses desde ese precio, precio del mismo mes del año anterior, volumen del mes y dólar observado. El valor central (P50) SHALL ser el promedio de los cuantiles 40, 50 y 60 del bosque, no la mediana sola, para que no repita un precio puntual del entrenamiento.

#### Scenario: Cuantiles ordenados
- **WHEN** se estima cualquier escenario válido
- **THEN** P10 ≤ P50 ≤ P90

#### Scenario: Sin precio del año anterior
- **WHEN** no hubo envíos el mismo mes del año anterior
- **THEN** se usa el último precio observado en su lugar

#### Scenario: Sin serie de dólar
- **WHEN** el panel no tiene dólar observado en ningún mes
- **THEN** el modelo se entrena sin esa variable

#### Scenario: Valor central que no copia el año anterior
- **WHEN** se calculan los pronósticos de temporada
- **THEN** menos de 2% tiene un valor central exactamente igual al precio del mismo mes del año anterior
