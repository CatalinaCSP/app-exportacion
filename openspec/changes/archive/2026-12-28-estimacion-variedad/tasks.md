# Tasks

## 1. Premio por variedad

- [x] 1.1 `premio_variedad(var, especie, mercado, mes)` en `R/fuente_odepa.R`: mediana del cociente variedad/especie del mismo mes del año en los 3 años previos (sin provisorios, al menos 20 t), con respaldo de todos los mercados; devuelve variedad, premio y fuente

## 2. Pestaña Estimación

- [x] 2.1 `app.R` pasa `e$var` a `mod_prediccion_server()` (`var = NULL` por defecto)
- [x] 2.2 Tabla «Referencia por variedad» bajo las tarjetas: variedad, premio en %, fuente y precio de referencia (valor central × premio), por volumen de 36 meses en el mercado con «Otras variedades» al final; oculta en `SIN_VARIEDAD`, sin serie, sin estimación o sin premios
- [x] 2.3 Nota de la tabla: es una referencia y el rango es el de la especie; en uva, «Otras variedades» incluye las variedades nuevas

## 3. Pruebas y cierre

- [x] 3.1 `tests/test_app.R`: ejemplo de la spec (1,10 / 1,20 / 1,15 → 1,15), provisorios y meses de menos de 20 t excluidos, respaldo de todos los mercados, sin premio, tabla con manzana, sin tabla en cereza y sin serie
- [x] 3.2 README y la pestaña de metodología
- [x] 3.3 Correr `Rscript tests/test_app.R`: debe terminar con «app ok»

## Workflow follow-up

- `openspec validate estimacion-variedad` y, ya implementado, `openspec archive -y estimacion-variedad`
- Publicar y comprobar la tabla en la app en línea
