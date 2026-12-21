## MODIFIED Requirements

### Requirement: Descarga incremental por mes
El sistema SHALL descargar solo los meses publicados en el catálogo de Aduanas que aún no tengan un agregado guardado en `data/processed/aduanas_mensual/`. El catálogo SHALL reconocer como archivo mensual de exportaciones todo recurso `.rar`/`.zip` cuyo nombre contenga «expo» (también abreviado, como «2018 JUN EXPO»), excluyendo los anexos de bultos, transporte y metadata.

#### Scenario: Mes ya procesado
- **WHEN** existe `aduanas_AAAA_MM.csv` para un mes del catálogo
- **THEN** ese mes no se descarga de nuevo

#### Scenario: Falla un archivo
- **WHEN** la descarga o el procesamiento de un mes falla
- **THEN** se emite una advertencia con el nombre del archivo y se continúa con los demás meses

#### Scenario: Nombre abreviado
- **WHEN** el catálogo de 2018 publica junio como «2018 JUN EXPO», junto a «2018 JUN EXPO DTRAN» y «2018 JUNIO EXPO BUL»
- **THEN** junio de 2018 se descarga desde «2018 JUN EXPO» y los anexos se ignoran, quedando un solo archivo por mes

### Requirement: Agregado por especie, país y mes
El sistema SHALL guardar, por cada archivo mensual, una fila por especie y país con kilos netos, kilos vendidos a firme, FOB en US$ y número de registros, sin conservar el `.txt` original. Los códigos arancelarios de cada especie SHALL cubrir las versiones del Sistema Armonizado vigentes desde 2015.

#### Scenario: Asignación de especie
- **WHEN** un registro tiene un código arancelario que calza con una especie configurada
- **THEN** se cuenta para esa especie; si no calza con ninguna, se descarta

#### Scenario: Mandarina antes de 2017
- **WHEN** un registro de 2015 o 2016 tiene el código 0805.20 (mandarinas, antes de la enmienda 2017)
- **THEN** se cuenta como Mandarina, igual que 0805.21, 0805.22 y 0805.29 desde 2017

#### Scenario: Unidad distinta de kilo neto
- **WHEN** la unidad de medida del registro no es kilo neto
- **THEN** el registro se descarta

#### Scenario: Mes del archivo
- **WHEN** un archivo contiene fechas de aceptación de varios meses
- **THEN** todo el agregado se asigna al mes predominante del archivo
