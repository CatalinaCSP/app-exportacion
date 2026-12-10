# ingesta-aduanas Specification

## Purpose
Obtener de datos.gob.cl los registros mensuales de exportación del Servicio Nacional de Aduanas y reducirlos a un agregado por especie, país de destino y mes, que es la base del modelo.

## Requirements

### Requirement: Descarga incremental por mes
El sistema SHALL descargar solo los meses publicados en el catálogo de Aduanas que aún no tengan un agregado guardado en `data/processed/aduanas_mensual/`.

#### Scenario: Mes ya procesado
- **WHEN** existe `aduanas_AAAA_MM.csv` para un mes del catálogo
- **THEN** ese mes no se descarga de nuevo

#### Scenario: Falla un archivo
- **WHEN** la descarga o el procesamiento de un mes falla
- **THEN** se emite una advertencia con el nombre del archivo y se continúa con los demás meses

### Requirement: Agregado por especie, país y mes
El sistema SHALL guardar, por cada archivo mensual, una fila por especie y país con kilos netos, kilos vendidos a firme, FOB en US$ y número de registros, sin conservar el `.txt` original.

#### Scenario: Asignación de especie
- **WHEN** un registro tiene un código arancelario que calza con una especie configurada
- **THEN** se cuenta para esa especie; si no calza con ninguna, se descarta

#### Scenario: Unidad distinta de kilo neto
- **WHEN** la unidad de medida del registro no es kilo neto
- **THEN** el registro se descarta

#### Scenario: Mes del archivo
- **WHEN** un archivo contiene fechas de aceptación de varios meses
- **THEN** todo el agregado se asigna al mes predominante del archivo

### Requirement: Limpieza de precios implausibles
El sistema MUST descartar registros con kilos o FOB no positivos, o con precio FOB/kg fuera del rango configurado (por defecto 0,10 a 40 US$/kg).

#### Scenario: Precio fuera de rango
- **WHEN** un registro tiene FOB/kg de 55 US$
- **THEN** no entra al agregado

### Requirement: Tolerancia a filas irregulares
El sistema SHALL leer filas con más campos de los esperados (por `;` dentro de descripciones) ubicando el código arancelario por su contenido, y MUST detenerse con un mensaje claro si el archivo tiene menos campos de los esperados.

#### Scenario: Descripción con punto y coma
- **WHEN** una fila trae 86 campos porque la descripción incluye `;`
- **THEN** se recuperan correctamente código, unidad, cantidad y FOB

#### Scenario: Cambio de formato
- **WHEN** la primera fila de un archivo tiene menos de 84 campos
- **THEN** el proceso falla indicando el archivo y que se revise el mapeo de columnas

### Requirement: Un solo archivo por mes
Al leer los agregados guardados, el sistema SHALL usar un único archivo por mes cuando haya más de uno para el mismo mes.

#### Scenario: Mes duplicado
- **WHEN** hay un agregado descargado y otro cargado manualmente para el mismo mes
- **THEN** se usa solo uno de ellos, elegido de forma determinista
