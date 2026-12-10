## ADDED Requirements

### Requirement: Precio de referencia desde meses relevantes
El "último precio" y el "precio de hace 12 meses" que usa el modelo, al entrenar y al estimar, SHALL salir solo de meses relevantes: con al menos 1% del volumen del mayor mes de la misma especie-mercado en los 12 meses anteriores, incluido el propio.

#### Scenario: Envío marginal fuera de temporada
- **WHEN** el último mes con envíos de cereza a China es abril 2026 con 94 t y en los 12 meses anteriores hubo un mes de 250.000 t
- **THEN** el último precio de referencia es el del último mes relevante (febrero 2026), no el de abril

#### Scenario: Sin mes relevante para el año anterior
- **WHEN** el mismo mes del año anterior no fue relevante o no tuvo envíos
- **THEN** el precio de hace 12 meses toma el valor del último precio de referencia
