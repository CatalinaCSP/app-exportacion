## ADDED Requirements

### Requirement: Nombres de país normalizados
El sistema SHALL guardar el país en mayúsculas sin tildes y SHALL leer como «N» la «Ñ» dañada de origen (el byte C3 seguido de «?»).

#### Scenario: Ñ dañada
- **WHEN** una declaración de febrero de 2026 trae el país «ESPAÃ?A»
- **THEN** el país se guarda como «ESPANA» y cuenta en el mercado España, no en «Otros»
