# Tasks

## 1. Descarga

- [x] 1.1 `descargar_url()`: falla si la respuesta trae `x-amzn-waf-action` («datos.gob.cl bloqueó la descarga automática») o llega vacía, sin pasar a los métodos de respaldo en el caso del bloqueo
- [x] 1.2 `descargar_aduanas()`: salta los meses ya presentes en cualquier agregado guardado; por cada mes que falla, mensaje «Aduanas no disponible: AAAA-MM (motivo)» con el enlace y la carpeta `data/raw/aduanas/`
- [x] 1.3 `scripts/actualizar_todo.R`: «Aduanas no disponible» y sus líneas van al registro

## 2. Pruebas y documentación

- [x] 2.1 `tests/test_app.R`: bloqueo simulado sin red (servidor local que responde 202 con el encabezado), respuesta vacía, mes cargado a mano que no se vuelve a bajar, mensaje en `MENSAJES_AL_REGISTRO`
- [x] 2.2 CLAUDE.md («Actualiza todo»: qué hacer si el registro dice «Aduanas no disponible») y README
- [x] 2.3 Correr `Rscript tests/test_app.R`: debe terminar con «app ok»

## Workflow follow-up

- `openspec validate aduanas-bloqueo` y, ya implementado, `openspec archive -y aduanas-bloqueo`
