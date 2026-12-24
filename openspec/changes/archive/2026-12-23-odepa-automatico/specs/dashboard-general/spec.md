## MODIFIED Requirements

### Requirement: Fuentes y vigencia
La app SHALL mostrar en el pie de página las fuentes, el último mes con datos y la fecha de entrenamiento del modelo, y en "Acerca de" qué se estima, las fuentes y las precauciones de interpretación: que el FOB es el declarado al embarque y en consignación puede diferir mucho del valor final (IVV), que el FOB no es el retorno al productor, que es un promedio por especie y que el rango no anticipa shocks nuevos. Si los últimos meses vienen solo de ODEPA, el pie y las notas SHALL indicar hasta qué mes hay datos de Aduanas y hasta cuál de ODEPA.

#### Scenario: Pie de página
- **WHEN** el último dato es de octubre de 2026
- **THEN** el pie indica las fuentes, "Datos de Aduanas hasta" ese mes y la fecha de entrenamiento

#### Scenario: Último mes solo de ODEPA
- **WHEN** Aduanas tiene datos hasta octubre de 2026 y ODEPA hasta noviembre de 2026
- **THEN** el pie, la portada y la pestaña de estimación dicen «Datos de Aduanas hasta oct 2026 y de ODEPA hasta nov 2026»

#### Scenario: Acerca de
- **WHEN** se abre la pestaña Acerca de
- **THEN** explica que el FOB declarado no es el precio liquidado, con la diferencia típica frente al valor final del Banco Central por especie, y que el FOB no es el retorno al productor
