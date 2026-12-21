## MODIFIED Requirements

### Requirement: Fuentes y vigencia
La app SHALL mostrar en el pie de página las fuentes, el último mes con datos y la fecha de entrenamiento del modelo, y en "Acerca de" qué se estima, las fuentes y las precauciones de interpretación: que el FOB es el declarado al embarque y en consignación puede diferir mucho del valor final (IVV), que el FOB no es el retorno al productor, que es un promedio por especie y que el rango no anticipa shocks nuevos.

#### Scenario: Pie de página
- **WHEN** el último dato es de octubre de 2026
- **THEN** el pie indica las fuentes, "Datos hasta" ese mes y la fecha de entrenamiento

#### Scenario: Acerca de
- **WHEN** se abre la pestaña Acerca de
- **THEN** explica que el FOB declarado no es el precio liquidado, con la diferencia típica frente al valor final del Banco Central por especie, y que el FOB no es el retorno al productor

### Requirement: Portada honesta
La portada SHALL presentar el dashboard como precio FOB declarado de referencia con rangos, y sus cifras de desempeño MUST salir de la validación realista (error típico hacia adelante, junto al de suponer el precio del año anterior, y cobertura del rango fuera de muestra), no de la validación de 1 mes con volumen real. La portada MUST NOT prometer más de lo que muestran los datos.

#### Scenario: Cifras de la portada
- **WHEN** se re-entrena el modelo
- **THEN** las cifras de la portada se actualizan con la nueva validación realista y el error típico se muestra junto al de suponer el precio del año anterior

#### Scenario: Servicios
- **WHEN** se abre la portada
- **THEN** la sección para productores dice «Referencia para conversar tu liquidación», aclara que lo recibido es el FOB menos comisión, embalaje, frío y materiales, y que la actualización llega con unos 2 meses de atraso

#### Scenario: Frases que prometen de más
- **WHEN** se abre la portada
- **THEN** no aparecen «lo que realmente ocurrió», «Tu liquidación frente al mercado» ni «Datos al día»

### Requirement: Identidad de marca
La app SHALL presentarse con la marca de la exportadora definida en `MARCA` (nombre, subtítulo y logo en la barra superior y en el título de la pestaña), con la paleta verde, naranja y crema de la interfaz. Inference MUST aparecer solo como crédito en el pie («Hecho por» con su logo), no como marca principal. Mientras `MARCA$demostracion` sea `TRUE`, el pie SHALL decir que la marca es de demostración.

#### Scenario: Barra superior y pie
- **WHEN** se abre el dashboard
- **THEN** la barra superior muestra el logo y el nombre de `MARCA$nombre` (hoy «Huerto Frutal»), y el pie muestra «Huerto Frutal · Exportadora de fruta fresca», «Huerto Frutal es una marca de demostración» y «Hecho por Inference» con el logo de Inference

### Requirement: Panorama de la portada
La portada SHALL mostrar una tarjeta por fruta con el precio FOB declarado de referencia de su mercado principal para el primer mes de temporada sin datos observados, indicando ese mes como «mes AAAA · estimado», con su rango probable y la comparación con el mismo mes del año anterior. Si la especie vendió a firme menos de `CONSIGNACION$umbral_firme` del volumen de los últimos `CONSIGNACION$meses`, la tarjeta SHALL decir «FOB declarado provisorio · N% a firme».

#### Scenario: Fruta con temporada lejana
- **WHEN** el último dato publicado es de octubre de 2026 y el kiwi a Europa está fuera de temporada hasta marzo
- **THEN** la tarjeta del kiwi dice «mar 2027 · estimado» y compara con marzo de 2026

#### Scenario: Fruta en consignación
- **WHEN** la cereza vendió a firme el 3% de su volumen en los últimos 36 meses
- **THEN** la tarjeta de la cereza dice «FOB declarado provisorio · 3% a firme», y la de la manzana (42% a firme) no lo dice
