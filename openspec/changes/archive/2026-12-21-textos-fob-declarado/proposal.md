# Proposal

## Why

La auditoría de diciembre de 2026 encontró que la app presentaba el FOB de los DUS como si fuera el precio real. Casi toda la cereza, el arándano, la uva, la ciruela, el durazno, la palta y los cítricos se exportan en consignación: el FOB declarado al embarque es una estimación del exportador y el valor final llega meses después con el Informe de Variación de Valor (IVV). Comparado con el valor final de la Balanza de pagos del Banco Central (que incorpora los IVV), lo declarado difirió por temporada en promedio ±30% en cereza y ±18–20% en uva, ciruela y palta, en cualquier dirección (cereza 2024–25: −13%), y se mueve 2 a 4 veces menos que el valor final. Además, la portada prometía cosas que la app no hace («Tu liquidación frente al mercado», «Datos al día», «validado contra lo que realmente ocurrió») y usaba jerga (P10–P90, mediana).

## What Changes

- Toda la app nombra el dato como «FOB declarado» (portada, Estimación, Histórico, Modelo y Acerca de).
- Especies con menos de 20% del volumen a firme en los últimos 36 meses (`CONSIGNACION` en `R/config.R`): la tarjeta de la portada dice «FOB declarado provisorio · N% a firme» y la pestaña Estimación muestra un aviso. Hoy: arándano, cereza, ciruela, durazno y nectarín, limón, mandarina, palta y uva de mesa (no pera, kiwi ni manzana, en las que lo declarado difirió del valor final solo ±5–9%).
- Portada: «comparado con lo que Aduanas publicó después» en vez de «validado contra lo que realmente ocurrió»; el error típico se muestra junto al de suponer el precio del año anterior; «Referencia para conversar tu liquidación» (con la aclaración de que el productor recibe el FOB menos comisión, embalaje, frío y materiales) en vez de «Tu liquidación frente al mercado»; «Actualización mensual … unos 2 meses de atraso» en vez de «Datos al día».
- Sin jerga en la UI: «rango probable (8 de cada 10 casos)» en vez de «P10–P90», «valor central» en vez de «mediana».
- Acerca de: explica la diferencia entre FOB declarado y valor final (con las cifras del Banco Central) y que el FOB no es el retorno al productor.
- Pie: «Huerto Frutal es una marca de demostración» mientras `MARCA$demostracion` sea `TRUE`.
- No obliga a re-descargar datos ni a re-entrenar el modelo.

## Capabilities

### New Capabilities

### Modified Capabilities
- `dashboard-general`: portada honesta (FOB declarado, consignación, liquidación, actualización), Acerca de y marca de demostración.
- `dashboard-estimacion`: aviso de consignación y textos del rango sin jerga.

## Impact

- `R/config.R` (`CONSIGNACION`, `MARCA$demostracion`), `R/dataset.R` (`pct_firme_reciente()`, `en_consignacion()`, `texto_consignacion()`), `app.R` (Acerca de y pie), `modules/mod_inicio.R`, `modules/mod_prediccion.R`, `modules/mod_historico.R`, `modules/mod_modelo.R`, `www/css/estilos.css`, `tests/test_app.R`.
