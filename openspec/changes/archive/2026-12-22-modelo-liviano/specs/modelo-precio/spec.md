## ADDED Requirements

### Requirement: Modelo liviano y coherente con su validación
El modelo final y la validación realista SHALL usar el mismo número de árboles (`NUM_ARBOLES`, hoy 300), de modo que las cifras de error y cobertura del dashboard correspondan al modelo publicado. El modelo SHALL guardarse con compresión xz.

#### Scenario: Tamaño del archivo
- **WHEN** se entrena el modelo con los 23 mercados
- **THEN** `models/modelo.rds` pesa cerca de 14 MB (antes 51 MB, con 500 árboles y gzip) y se carga en alrededor de un segundo
