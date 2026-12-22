# competencia-ue Specification

## Purpose

TBD - created by archiving change competencia-ue. Update Purpose after archive.

## Requirements

### Requirement: Importaciones de la UE por origen
El sistema SHALL bajar de Eurostat (Comext DS-045409, sin clave) las toneladas y el valor en euros que la Unión Europea (27 países) importa cada mes, desde 2015, por país de origen y especie, usando los códigos de 6 dígitos de `EUROSTAT_PRODUCTOS`. MUST excluir los países de la UE y los agregados, y SHALL guardar el resultado en `data/raw/eurostat/importaciones_ue.csv`.

#### Scenario: Mandarina con cambio de código
- **WHEN** se bajan las importaciones de mandarina
- **THEN** se suman 0805.20 (hasta 2016) y 0805.21, 0805.22 y 0805.29 (desde 2017)

#### Scenario: Namibia
- **WHEN** se lee el archivo guardado
- **THEN** el origen «NA» se lee como Namibia, no como dato faltante

### Requirement: Eurostat no detiene la actualización
Si Eurostat no responde, el sistema SHALL conservar los datos guardados y seguir con la actualización. Los datos de Eurostat MUST NOT obligar a reentrenar el modelo, que no los usa.

#### Scenario: Eurostat caído
- **WHEN** la API de Eurostat falla al actualizar
- **THEN** se informa en el registro y se mantiene `importaciones_ue.csv`

### Requirement: Orígenes principales
Para cada especie, el sistema SHALL elegir los 5 orígenes de fuera de la UE con más toneladas en los últimos 36 meses, más Chile siempre que tenga envíos.

#### Scenario: Arándano
- **WHEN** se eligen los orígenes del arándano
- **THEN** aparecen Perú, Marruecos, Chile y Sudáfrica
