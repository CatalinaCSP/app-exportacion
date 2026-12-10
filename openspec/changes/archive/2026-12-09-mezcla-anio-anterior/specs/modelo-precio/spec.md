## ADDED Requirements

### Requirement: Mezcla con el precio del año anterior
Para los meses que están a `MEZCLA$desde_meses` o más meses del último dato publicado, y que tienen precio observado relevante del mismo mes del año anterior, la estimación SHALL ser el promedio ponderado (`MEZCLA$peso_anio_anterior`) entre la mediana del modelo y ese precio. P10 y P90 SHALL desplazarse en la misma cantidad que la mediana. El pronóstico encadenado MUST usar la mediana del modelo sin mezclar.

#### Scenario: Mes lejano con precio del año anterior
- **WHEN** el último dato es de octubre de 2026 y se estima febrero de 2027 para una especie-mercado con precio relevante en febrero de 2026
- **THEN** la mediana es el promedio de la mediana del modelo y el precio de febrero de 2026

#### Scenario: Mes cercano
- **WHEN** se estima noviembre o diciembre de 2026 con datos hasta octubre de 2026
- **THEN** la estimación es la del modelo, sin mezcla
