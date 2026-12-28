# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
