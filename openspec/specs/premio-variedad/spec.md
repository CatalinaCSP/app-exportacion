# premio-variedad Specification

## Purpose

Calcular cuánto más o menos se ha pagado una variedad frente a toda su especie en un mercado y mes del año, para dar al productor una referencia de su variedad a partir de la estimación de la especie.

## Requirements

### Requirement: Premio típico de la variedad
Para una variedad, un mercado y un mes objetivo, el premio típico SHALL ser la mediana del cociente entre el precio de la variedad y el de toda su especie en ese mercado. Se toman los meses del mismo mes del año, en los 3 años previos al mes objetivo, con valor final (no provisorios) y con al menos 20 t de la variedad. El precio de la especie para el cociente SHALL salir de la misma serie de ODEPA.

#### Scenario: Granny Smith a Estados Unidos en marzo
- **WHEN** en marzo de los 3 años previos la Granny Smith valió 1,10, 1,20 y 1,15 veces la manzana en Estados Unidos
- **THEN** su premio típico para marzo es 1,15 (+15%)

#### Scenario: Meses provisorios
- **WHEN** el mismo mes del año anterior todavía es provisorio
- **THEN** no entra en la mediana

#### Scenario: Mes con poco volumen
- **WHEN** en marzo de un año la variedad envió menos de 20 t a ese mercado
- **THEN** ese marzo no entra en la mediana

### Requirement: Premio de todos los mercados como respaldo
Si el mercado no tiene ningún mes que cumpla las condiciones, el premio SHALL calcularse igual, pero con todos los mercados juntos, e indicarse que es de todos los mercados. Si tampoco hay, la variedad MUST NOT tener premio en ese mes.

#### Scenario: Mercado sin historia de la variedad
- **WHEN** la pera Coscia no tiene meses de marzo con al menos 20 t en Brasil, pero sí en el total
- **THEN** se usa el premio de la Coscia en todos los mercados, marcado como de todos los mercados

#### Scenario: Sin historia
- **WHEN** la variedad no tiene ningún mes de marzo con al menos 20 t en ningún mercado
- **THEN** no tiene premio en marzo
