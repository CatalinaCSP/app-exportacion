## ADDED Requirements

### Requirement: Identidad de marca
La app SHALL presentarse con la marca de la exportadora definida en `MARCA` (nombre, subtítulo y logo en la barra superior y en el título de la pestaña), con la paleta verde, naranja y crema de la interfaz. Inference MUST aparecer solo como crédito en el pie («Hecho por» con su logo), no como marca principal.

#### Scenario: Barra superior y pie
- **WHEN** se abre el dashboard
- **THEN** la barra superior muestra el logo y el nombre de `MARCA$nombre` (hoy «Huerto Frutal»), y el pie muestra «Huerto Frutal · Exportadora de fruta fresca» y «Hecho por Inference» con el logo de Inference

### Requirement: Panorama de la portada
La portada SHALL mostrar una tarjeta por fruta con el precio de referencia de su mercado principal para el primer mes de temporada sin datos observados, indicando ese mes como «mes AAAA · estimado», con su rango P10–P90 y la comparación con el mismo mes del año anterior.

#### Scenario: Fruta con temporada lejana
- **WHEN** el último dato publicado es de octubre de 2026 y el kiwi a Europa está fuera de temporada hasta marzo
- **THEN** la tarjeta del kiwi dice «mar 2027 · estimado» y compara con marzo de 2026
