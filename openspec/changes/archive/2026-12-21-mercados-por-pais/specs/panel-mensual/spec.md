## MODIFIED Requirements

### Requirement: Agrupación en mercados
El sistema SHALL agrupar los países de destino en los mercados configurados en `MERCADOS`, sin distinguir mayúsculas ni tildes, reconociendo las glosas truncadas de Aduanas, y asignar a "Otros" los que no calcen. Los países con al menos 5% del volumen de su región SHALL ser mercados propios: Países Bajos, Reino Unido, España, Alemania e Italia; India, Taiwán, Corea del Sur y Japón; Brasil, Colombia, Ecuador, México y Argentina. El resto de cada región SHALL agruparse en «Europa (otros)», «Asia (otros)» y «Latinoamérica (otros)». Estados Unidos, China, Canadá, Oceanía y Medio Oriente y África siguen como mercados. Cada mercado SHALL tener su región en `REGION_MERCADO`. "Otros" MUST quedar bajo 0,5% del volumen.

#### Scenario: Hong Kong
- **WHEN** el país de destino es HONG KONG
- **THEN** se asigna al mercado China, porque recibe menos de 1% de lo que va a China, a un precio parecido

#### Scenario: Glosa truncada
- **WHEN** el país de destino viene como «PAISES BAJO» o «REPUBLICA CHECA»
- **THEN** se asigna al mercado Países Bajos o Europa (otros), respectivamente

#### Scenario: País chico de una región
- **WHEN** el país de destino es PERU o RUSIA
- **THEN** se asigna a Latinoamérica (otros) o Europa (otros), respectivamente

#### Scenario: Oceanía
- **WHEN** el país de destino es NUEVA ZELANDIA o AUSTRALIA
- **THEN** se asigna al mercado Oceanía

#### Scenario: Revisión de "Otros"
- **WHEN** se construye el dataset
- **THEN** se informan los países con más volumen que quedaron en "Otros"

## ADDED Requirements

### Requirement: Orden de los mercados
Las listas de mercados de una especie (mercado principal de la portada, mercado por defecto de Estimación y mercados por defecto del Histórico) SHALL ordenarse por volumen, con los grupos «Europa (otros)», «Asia (otros)», «Latinoamérica (otros)» y "Otros" al final.

#### Scenario: Grupo con más volumen que un país
- **WHEN** la manzana mandó más a «Latinoamérica (otros)» que a Brasil en los últimos 36 meses
- **THEN** el mercado principal de la manzana es Brasil, y «Latinoamérica (otros)» aparece después de todos los países
