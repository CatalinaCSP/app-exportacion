## MODIFIED Requirements

### Requirement: Panorama de la portada
La portada SHALL mostrar una tarjeta por fruta con el precio FOB de referencia de su mercado principal para el mes peak de la temporada en curso o la siguiente, indicando ese mes como «mes AAAA · mes peak · estimado», con su rango probable y la comparación con el mismo mes del año anterior. El mes peak SHALL ser el de más volumen supuesto de la primera temporada (meses seguidos que no son de envíos marginales) que llegue a `VISIBLE$frac_destacado` del volumen del mes de más volumen de esa especie-mercado. La tarjeta MUST NOT mostrar un mes anterior al mes actual ni un mes de envíos marginales. Si el rango es muy incierto, SHALL decir «Rango muy incierto» en vez de los números. El mini-gráfico MUST NOT mostrar los meses de envíos marginales. Si la especie no tiene serie en el Banco Central y vendió a firme menos de `CONSIGNACION$umbral_firme` del volumen de los últimos `CONSIGNACION$meses`, la tarjeta SHALL decir «FOB declarado provisorio · N% a firme».

#### Scenario: Cereza en su mes peak
- **WHEN** hoy es diciembre de 2026, el último dato es de octubre de 2026 y la cereza a China manda en noviembre cerca de 3% del volumen de enero
- **THEN** la tarjeta de la cereza dice «ene 2027 · mes peak · estimado» y no muestra noviembre

#### Scenario: Fruta con temporada lejana
- **WHEN** el último dato publicado es de octubre de 2026 y el kiwi a Europa está fuera de temporada hasta marzo, con su mes de más volumen en mayo
- **THEN** la tarjeta del kiwi dice «may 2027 · mes peak · estimado» y compara con mayo de 2026

#### Scenario: Temporada en curso que solo tiene la cola
- **WHEN** a la manzana a Latinoamérica solo le quedan noviembre y diciembre de la temporada en curso, con menos de la mitad del volumen de su mes peak
- **THEN** la tarjeta muestra el mes de más volumen de la temporada siguiente (julio de 2027)

#### Scenario: Mes que ya pasó
- **WHEN** hoy es diciembre de 2026 y noviembre de 2026 sería el mes de más volumen de la palta a Europa
- **THEN** la tarjeta no muestra noviembre de 2026

#### Scenario: Fruta en consignación
- **WHEN** el limón vendió a firme menos de 20% de su volumen en los últimos 36 meses y no tiene serie en el Banco Central
- **THEN** la tarjeta del limón dice «FOB declarado provisorio · N% a firme», y la de la manzana no lo dice
