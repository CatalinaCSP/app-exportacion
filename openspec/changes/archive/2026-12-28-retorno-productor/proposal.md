# Proposal

## Why

El productor no cobra el FOB sino el retorno: el FOB menos la comisión de la exportadora, los materiales, el packing y el frío, y el flete, y repartido entre todos los kilos que entregó, no solo los exportados. La app le da el FOB y lo deja solo con el resto. Una calculadora le permite comparar su liquidación con el precio de mercado y simular, por ejemplo, cuánto cambia el retorno con más fruta exportable.

Los costos cambian mucho entre exportadoras, packings, calibres y variedades, y no hay datos públicos de ellos. Por eso la calculadora es opcional, viene cerrada y sus casillas de costos vienen vacías: se llenan con los números de la propia liquidación o contrato, sin valores supuestos.

## What Changes

- **Estimación:** sección plegable «Calcula tu retorno (opcional)», cerrada por defecto, bajo las tarjetas. Entradas: FOB en US$/kg (vacío = el valor central estimado), comisión (% del FOB), materiales y embalaje, packing y frío, flete y otros costos (US$ por caja), y fruta exportable (% de lo entregado). Usa los kilos por caja de la barra lateral.
- Resultado: retorno por caja, por kilo exportado y, si se indica el % exportable, por kilo entregado, en US$ y en pesos con el último dólar observado.
- Sin costos ingresados no muestra retorno: pide los de la liquidación.
- **Sin cambios al modelo ni a los datos.**

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `dashboard-estimacion`: se agregan los requisitos «Calculadora de retorno» y «Alcance de la calculadora de retorno».

## Impact

- `R/config.R` (o un archivo nuevo de utilidades): función pura `retorno_productor()`.
- `modules/mod_prediccion.R`, `www/css/estilos.css`, `tests/test_app.R`, README y metodología.
