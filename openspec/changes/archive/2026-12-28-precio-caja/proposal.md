# Proposal

## Why

La app da todos los precios en US$ por kilo neto, pero el productor y el exportador negocian y liquidan por caja (cereza en cajas de 5 kg, uva de 8,2 kg, manzana de 18 kg). Hoy cada usuario tiene que hacer la cuenta: US$ 4,50/kg de cereza son US$ 22,50 por caja de 5 kg. Mostrar también el precio por caja hace la cifra útil sin hacer cuentas.

Los DUS de Aduanas no traen el número de cajas por ítem: los bultos vienen en un anexo aparte y por declaración completa. Por eso el peso de la caja no se puede medir en los datos. Se usa el formato típico de cada especie, editable, y la app dice que es un formato de referencia.

## What Changes

- `CAJA_KG` en `R/config.R`: kilos netos de la caja típica de cada especie.
- **Estimación:** un campo «Kilos por caja» en la barra lateral, que toma el formato típico al elegir la especie y se puede cambiar. La tarjeta del precio estimado y la del rango muestran además el equivalente por caja.
- **Inicio:** cada tarjeta de fruta muestra, bajo el precio por kilo, el equivalente por caja típica.
- Los gráficos, tablas y el modelo siguen en US$/kg. **Sin cambios al modelo** ni a los datos.

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `dashboard-estimacion`: se agrega el requisito «Precio por caja» (los existentes no cambian).
- `dashboard-general`: se agrega el requisito «Precio por caja en Inicio».

## Impact

- `R/config.R`: `CAJA_KG` y `caja_kg()`.
- `modules/mod_prediccion.R`, `modules/mod_inicio.R`, `www/css/estilos.css`.
- `tests/test_app.R`, README y la pestaña de metodología.
