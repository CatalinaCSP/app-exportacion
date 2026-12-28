## MODIFIED Requirements

### Requirement: Fuentes y vigencia
La app SHALL mostrar en el pie de página las fuentes, el último mes con datos y la fecha de entrenamiento del modelo. En "Acerca de" SHALL mostrar qué se estima, las fuentes y las precauciones de interpretación:
- que el FOB es el declarado al embarque y en consignación puede diferir mucho del valor final (IVV);
- que el valor final viene de ODEPA por mercado y que sus últimos meses usan un ajuste típico;
- que el FOB no es el retorno al productor;
- que es un promedio por especie;
- que el rango no anticipa shocks nuevos.

Si los últimos meses vienen solo de ODEPA, el pie y las notas SHALL indicar hasta qué mes hay datos de Aduanas y hasta cuál de ODEPA.

#### Scenario: Pie de página
- **WHEN** el último dato es de octubre de 2026
- **THEN** el pie indica las fuentes (ODEPA con el valor final por país, y el Banco Central solo con el dólar), "Datos de Aduanas hasta" ese mes y la fecha de entrenamiento

#### Scenario: Último mes solo de ODEPA
- **WHEN** Aduanas tiene datos hasta octubre de 2026 y ODEPA hasta noviembre de 2026
- **THEN** el pie, la portada y la pestaña de estimación dicen «Datos de Aduanas hasta oct 2026 y de ODEPA hasta nov 2026»

#### Scenario: Acerca de
- **WHEN** se abre la pestaña Acerca de
- **THEN** explica que el FOB declarado no es el precio liquidado, con la diferencia típica frente al valor final por especie; que el error y el rango se miden contra el valor final de cada mercado; y que el FOB no es el retorno al productor

### Requirement: Panorama de la portada
La portada SHALL mostrar una tarjeta por fruta con el precio FOB de referencia de su mercado principal para el mes peak de la temporada en curso o la siguiente, indicando ese mes como «mes AAAA · mes peak · estimado», con su rango probable y la comparación con el mismo mes del año anterior.

El mes peak SHALL ser el de más volumen supuesto de la primera temporada (meses seguidos que no son de envíos marginales) que llegue a `VISIBLE$frac_destacado` del volumen del mes de más volumen de esa especie-mercado. La tarjeta MUST NOT mostrar un mes anterior al mes actual ni un mes de envíos marginales. Si el rango es muy incierto, SHALL decir «Rango muy incierto» en vez de los números. El mini-gráfico MUST NOT mostrar los meses de envíos marginales.

La tarjeta SHALL decir cómo se obtiene el precio:
- «FOB ajustado · valor final ODEPA» si la especie aprende del valor final;
- «Valor central declarado · rango según valor final» si aprende de lo declarado.

La tarjeta MUST NOT decir «FOB declarado provisorio»: todas las especies tienen valor final.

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
- **WHEN** el limón vendió a firme menos de 20% de su volumen en los últimos 36 meses
- **THEN** la tarjeta del limón dice «Valor central declarado · rango según valor final» y no «FOB declarado provisorio»

#### Scenario: Cómo se obtiene el precio
- **WHEN** se abre la portada
- **THEN** la tarjeta de la mandarina dice «FOB ajustado · valor final ODEPA»
