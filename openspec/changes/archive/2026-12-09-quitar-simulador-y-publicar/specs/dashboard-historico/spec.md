## MODIFIED Requirements

### Requirement: Tabla descargable
La pestaña SHALL mostrar una tabla con mes, mercado, FOB US$/kg, toneladas, FOB en miles de US$ y % a firme, del más reciente al más antiguo, descargable en CSV y Excel. La descarga SHALL incluir todas las filas filtradas, no solo la página visible, en un archivo con el nombre de la especie.

#### Scenario: Exportar
- **WHEN** el usuario pulsa «Descargar CSV» o «Descargar Excel» con una tabla de varias páginas
- **THEN** descarga todas las filas filtradas, en un archivo cuyo nombre incluye la especie
