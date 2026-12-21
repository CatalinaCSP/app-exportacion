## MODIFIED Requirements

### Requirement: Fuente principal y respaldo
El sistema SHALL obtener el dólar observado (serie F073.TCO.PRE.Z.D) desde la API del Banco Central cuando existan `BCCH_USER` y `BCCH_PASS`, y desde mindicador.cl en caso contrario o si la API falla. La respuesta de la API MUST leerse correctamente tanto si viene en UTF-8 como en Latin-1.

#### Scenario: Sin credenciales
- **WHEN** `BCCH_USER` o `BCCH_PASS` están vacías
- **THEN** se usa mindicador.cl y se informa la fuente usada

#### Scenario: Respuesta del Banco Central en Latin-1
- **WHEN** hay credenciales válidas y la API responde con texto en Latin-1 (por ejemplo, "Dólar")
- **THEN** la respuesta se parsea sin error y se informa "API Banco Central" como fuente
