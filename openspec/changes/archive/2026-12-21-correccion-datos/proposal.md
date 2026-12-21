# Proposal

## Why

La auditoría de diciembre de 2026 encontró tres huecos en los datos: faltaba la mandarina de 2015 y 2016 (hasta 2016 su código arancelario era 0805.20 y el patrón solo buscaba 0805.21/22/29), faltaba junio de 2018 completo (en el catálogo de datos.gob.cl se llama «2018 JUN EXPO» y el filtro exigía «export») y varios países caían en «Otros» por glosas truncadas («PAISES BAJO», «TERRITORIOS FRANCESE») o porque no estaban en ningún mercado (Nueva Zelandia, Australia, Malta, Chipre, Bulgaria, República Checa, Guyana…).

## What Changes

- Mandarina: patrón `^0805(20|21|22|29)`. Se reprocesaron los 24 meses de 2015–2016: el resto de las especies quedó idéntico y se agregaron 173 mil t de mandarina (US$ 1,08/kg).
- Catálogo de Aduanas: reconoce «expo» y excluye los anexos «bul», «dtran», «transp» y «metadata». Se descargó junio de 2018 (248 mil t). Todos los años 2015–2025 quedan con exactamente un archivo por mes.
- Mercados: más países de Europa y Latinoamérica, glosas truncadas y un mercado nuevo, **Oceanía** (Nueva Zelandia, Australia, Nueva Caledonia…), con su color en `COLORES_MERCADO`. «Otros» queda en 0,02% del volumen.
- Pruebas de cobertura en `tests/test_app.R`: ningún mes faltante, cada especie con datos en todos los años completos, «Otros» bajo 0,5%.
- **Obliga a re-descargar** 2015–2016 y junio de 2018 (ya hecho) y a **re-entrenar** (hecho con `actualizar_todo.R --forzar`).

## Comparación del modelo

Validación realista antes → después: error hacia adelante 8,92% → 8,90% (precio del año anterior: 9,59% en ambos), cobertura del rango 82,8% → 82,8%. Por especie: palta 10,1% → 9,3%, cereza 11,2% → 12,3%, el resto ±0,4 pp.

## Capabilities

### New Capabilities

### Modified Capabilities
- `ingesta-aduanas`: nombres abreviados en el catálogo y código de mandarina antes de 2017.
- `panel-mensual`: mercado Oceanía, glosas truncadas y «Otros» bajo 0,5%.

## Impact

- `R/config.R` (`ESPECIES`, `MERCADOS`), `R/fuente_aduanas.R` (`catalogo_aduanas()`), `R/graficos.R` (`COLORES_MERCADO`), `tests/test_app.R`.
- Datos: `data/processed/aduanas_mensual/aduanas_2015_*.csv`, `aduanas_2016_*.csv`, `aduanas_2018_06.csv` (nuevo), `data/processed/dataset.rds`, `models/`.
