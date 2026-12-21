## MODIFIED Requirements

### Requirement: Resultado del escenario
La pestaña SHALL mostrar el precio FOB estimado (declarado, valor central), el rango probable y la variación frente al mismo mes del año anterior, o "sin dato" si ese mes no hubo envíos, junto con una tabla de los datos usados en la estimación. La UI MUST NOT usar los términos «P10–P90» ni «mediana».

#### Scenario: Aviso fuera de temporada
- **WHEN** el mes elegido está fuera de temporada
- **THEN** se muestra un aviso de que la estimación es poco confiable

#### Scenario: Especie en consignación
- **WHEN** la especie elegida vendió a firme menos de `CONSIGNACION$umbral_firme` de su volumen de los últimos `CONSIGNACION$meses`
- **THEN** se muestra un aviso de que se vende mayormente en consignación, con su % a firme, y de que el FOB declarado al embarque es provisorio

### Requirement: Texto del rango según la validación
La tarjeta del rango probable SHALL explicar su confiabilidad con datos de la validación realista. Si el error de la especie-mercado es alto, SHALL decir que el rango es más incierto; si no, SHALL decir cuántos de cada 10 precios publicados cayeron en el rango.

#### Scenario: Mercado estable
- **WHEN** el error típico de la especie-mercado no supera en 30% al error general
- **THEN** la tarjeta dice «En las pruebas, N de cada 10 precios publicados cayeron en el rango»
