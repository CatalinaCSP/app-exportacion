## MODIFIED Requirements

### Requirement: Filtros
La pestaña SHALL permitir elegir una especie, uno o más mercados (por defecto los tres de mayor volumen para esa especie), un rango de años (por defecto los últimos cinco) y el precio a mostrar: «Ajustado (valor final)», por defecto, o «Declarado en Aduanas», con una nota que explique cuál se ve.

#### Scenario: Mercados por defecto
- **WHEN** el usuario elige una especie
- **THEN** quedan seleccionados los tres mercados con más volumen de esa especie

#### Scenario: Precio declarado
- **WHEN** el usuario elige «Declarado en Aduanas»
- **THEN** los gráficos de precio muestran el FOB declarado en los DUS

### Requirement: Tabla descargable
La pestaña SHALL mostrar una tabla con mes, mercado, FOB ajustado y declarado en US$/kg, tipo de ajuste, toneladas, FOB ajustado en miles de US$ y % a firme, del más reciente al más antiguo, descargable en CSV y Excel. La descarga SHALL incluir todas las filas filtradas, no solo la página visible, en un archivo con el nombre de la especie.

#### Scenario: Exportar
- **WHEN** el usuario pulsa «Descargar CSV» o «Descargar Excel» con una tabla de varias páginas
- **THEN** descarga todas las filas filtradas, en un archivo cuyo nombre incluye la especie
