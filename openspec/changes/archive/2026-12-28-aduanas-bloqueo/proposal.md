# Proposal

## Why

Desde dic-2026, datos.gob.cl responde a las descargas automáticas con un desafío anti-bots de AWS: un HTTP 202 sin contenido y el encabezado `x-amzn-waf-action: challenge`. Hoy eso pasa desapercibido:

1. `descargar_url()` acepta el 202 vacío como si fuera el archivo.
2. El error aparece al descomprimir («No hay .txt dentro…») como un `warning` que solo sale en la consola.
3. Como no llegó ningún mes, el registro dice «Sin meses nuevos de Aduanas ni cambios en ODEPA», lo que según CLAUDE.md significa «no hace falta publicar».

La app sigue recibiendo los meses nuevos desde ODEPA, pero pierde en silencio los datos de Aduanas (kilos exactos y % a firme), y nadie se entera.

## What Changes

- Una respuesta sin contenido, o con el encabezado del desafío anti-bots, se trata como fallo de la descarga, con un mensaje claro.
- Cuando un mes del catálogo no se puede bajar, el registro dice «Aduanas no disponible», con el mes, el motivo, el enlace directo para bajarlo desde el navegador y la carpeta donde dejarlo (`data/raw/aduanas/`). La actualización sigue con ODEPA, como hoy.
- Antes de descargar un mes, se revisa si ya está en algún agregado guardado, incluidos los procesados a mano con otro nombre. Así un mes que llegó a mano no se vuelve a bajar.
- CLAUDE.md: qué hacer cuando el registro dice «Aduanas no disponible».
- No toca el modelo ni los datos. No obliga a re-descargar ni a re-entrenar.

## Capabilities

### New Capabilities

### Modified Capabilities
- `ingesta-aduanas`: la descarga incremental también salta los meses cargados a mano, y una falla de descarga queda en el registro con el enlace para bajarla a mano (requisito «Descarga incremental por mes» modificado y requisito nuevo sobre la descarga bloqueada).

## Impact

- `R/utils_http.R` (`descargar_url()`), `R/fuente_aduanas.R` (`descargar_aduanas()`) y `scripts/actualizar_todo.R` (mensajes que van al registro).
- `tests/test_app.R`: el bloqueo simulado sin red y un mes manual que no se vuelve a bajar.
- CLAUDE.md y README.
