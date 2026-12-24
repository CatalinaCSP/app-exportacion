## MODIFIED Requirements

### Requirement: Resultado del escenario
La pestaña SHALL mostrar el precio FOB estimado (valor central), el rango probable y la variación frente al mismo mes del año anterior, o "sin dato" si ese mes no hubo envíos, junto con una tabla de los datos usados en la estimación. Si el rango es muy incierto, la tarjeta del rango SHALL decir «Muy incierto» en vez de los números. La UI MUST NOT usar los términos «P10–P90» ni «mediana».

#### Scenario: Aviso fuera de temporada
- **WHEN** el mes elegido está fuera de temporada o es de envíos marginales
- **THEN** se muestra un aviso de que ese mes no tiene estimación, sin precio ni rango

#### Scenario: Rango muy incierto
- **WHEN** el P90 del mes elegido supera `VISIBLE$ratio_max` veces su P10, o su P10 es menor que `VISIBLE$p10_min` veces el valor central
- **THEN** la tarjeta del rango dice «Muy incierto», y el gráfico no muestra la barra del rango de ese mes ni sus números

#### Scenario: Especie en consignación
- **WHEN** la especie elegida vendió a firme menos de `CONSIGNACION$umbral_firme` de su volumen de los últimos `CONSIGNACION$meses` (por ejemplo, mandarina)
- **THEN** el aviso dice de qué precio aprende la estimación (en la mandarina, el ajustado con el valor final de ODEPA) y no dice que la especie no tiene serie

#### Scenario: Especie que aprende de lo declarado
- **WHEN** la especie elegida no está en `AJUSTE$entrena_ajustado` (por ejemplo, cereza o limón)
- **THEN** se muestra un aviso de que el valor central sigue el FOB declarado y el rango está calibrado contra el valor final que registra ODEPA
