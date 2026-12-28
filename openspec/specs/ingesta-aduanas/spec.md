# ingesta-aduanas Specification

## Purpose
Obtener de datos.gob.cl los registros mensuales de exportación del Servicio Nacional de Aduanas y reducirlos a un agregado por especie, país de destino y mes, que es la base del modelo.

## Requirements

### Requirement: Descarga incremental por mes
El sistema SHALL descargar solo los meses del catálogo de Aduanas que aún no estén en ningún agregado guardado en `data/processed/aduanas_mensual/`, se llame como se llame el archivo. El catálogo SHALL reconocer como archivo mensual de exportaciones todo recurso `.rar`/`.zip` cuyo nombre contenga «expo» (también abreviado, como «2018 JUN EXPO»), excluyendo los anexos de bultos, transporte y metadata.

#### Scenario: Mes ya procesado
- **WHEN** existe `aduanas_AAAA_MM.csv` para un mes del catálogo
- **THEN** ese mes no se descarga de nuevo

#### Scenario: Mes cargado a mano
- **WHEN** noviembre de 2026 se procesó desde un `.rar` dejado a mano y quedó en `exportaciones-noviembre-2026.csv`
- **THEN** noviembre de 2026 no se descarga de nuevo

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

### Requirement: Nombres de país normalizados
El sistema SHALL guardar el país en mayúsculas sin tildes y SHALL leer como «N» la «Ñ» dañada de origen (el byte C3 seguido de «?»).

#### Scenario: Ñ dañada
- **WHEN** una declaración de febrero de 2026 trae el país «ESPAÃ?A»
- **THEN** el país se guarda como «ESPANA» y cuenta en el mercado España, no en «Otros»

### Requirement: Descarga bloqueada
Una descarga con respuesta exitosa pero sin contenido, o con el encabezado `x-amzn-waf-action`, MUST tratarse como fallo, con el mensaje «datos.gob.cl bloqueó la descarga automática» si trae ese encabezado. MUST NOT intentar saltarse el bloqueo.

#### Scenario: Desafío anti-bots
- **WHEN** datos.gob.cl responde 202, sin contenido y con `x-amzn-waf-action: challenge`
- **THEN** la descarga falla con «datos.gob.cl bloqueó la descarga automática» y no se intenta procesar el archivo

#### Scenario: Respuesta vacía
- **WHEN** una descarga responde 200 sin contenido
- **THEN** la descarga falla indicando que el archivo llegó vacío

### Requirement: Aduanas no disponible en el registro
Cuando un mes del catálogo no se puede descargar o procesar, el registro de la actualización SHALL decir «Aduanas no disponible», con el mes, el motivo, el enlace directo del archivo y que se puede bajar desde el navegador y dejar en `data/raw/aduanas/`. La actualización SHALL seguir con las demás fuentes.

#### Scenario: Noviembre bloqueado
- **WHEN** el catálogo publica noviembre de 2026 y su descarga está bloqueada
- **THEN** el registro dice «Aduanas no disponible: 2026-11 (datos.gob.cl bloqueó la descarga automática)», con el enlace y la carpeta, y la actualización sigue con ODEPA, el dólar y Eurostat

#### Scenario: Archivo dejado a mano
- **WHEN** el usuario deja ese `.rar` en `data/raw/aduanas/` y vuelve a correr la actualización
- **THEN** noviembre se procesa desde el archivo, no se intenta descargar y el registro no dice «Aduanas no disponible»
