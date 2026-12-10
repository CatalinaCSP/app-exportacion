## MODIFIED Requirements

### Requirement: Selección del escenario
La pestaña SHALL ofrecer las especies ordenadas por volumen exportado, los mercados de esa especie con envíos en los últimos 36 meses ordenados por volumen, y los 15 meses siguientes al último dato, marcando los que están fuera de temporada y los que ya pasaron sin datos publicados, preseleccionando el primero en temporada e indicando hasta qué mes hay datos.

#### Scenario: Cambio de especie
- **WHEN** el usuario elige otra especie
- **THEN** la lista de mercados se actualiza y se selecciona el de mayor volumen

#### Scenario: Mes pasado sin datos publicados
- **WHEN** hoy es diciembre de 2026 y el último dato es de octubre de 2026
- **THEN** noviembre de 2026 aparece como "nov 2026 (ya pasó, sin datos publicados)" y la nota indica "Datos de Aduanas hasta oct 2026"
