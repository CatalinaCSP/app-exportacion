## MODIFIED Requirements

### Requirement: Agrupación en mercados
El sistema SHALL agrupar los países de destino en los mercados configurados (Estados Unidos, China, Europa, Asia (otros), Latinoamérica, Canadá, Oceanía, Medio Oriente y África) sin distinguir mayúsculas ni tildes, reconociendo las glosas truncadas de Aduanas, y asignar a "Otros" los que no calcen. "Otros" MUST quedar bajo 0,5% del volumen.

#### Scenario: Hong Kong
- **WHEN** el país de destino es HONG KONG
- **THEN** se asigna al mercado China

#### Scenario: Glosa truncada
- **WHEN** el país de destino viene como «PAISES BAJO» o «REPUBLICA CHECA»
- **THEN** se asigna al mercado Europa

#### Scenario: Oceanía
- **WHEN** el país de destino es NUEVA ZELANDIA o AUSTRALIA
- **THEN** se asigna al mercado Oceanía

#### Scenario: Revisión de "Otros"
- **WHEN** se construye el dataset
- **THEN** se informan los países con más volumen que quedaron en "Otros"
