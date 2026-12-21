# Proposal

## Why

El dashboard se veía como un producto de Inference (logo, nombre y colores índigo, y una portada que ofrecía servicios de consultoría). Se quiere que parezca el dashboard de una empresa exportadora de fruta, y dejar a Inference solo como crédito de quien lo hizo.

## What Changes

- Marca visible: **Huerto Frutal** (nombre ficticio, en `MARCA$nombre` de `R/config.R`), con subtítulo «Fruta fresca de Chile · Precios de exportación» y logo propio (fruta naranja con hoja sobre círculo verde, `logo_marca()`).
- Paleta de la interfaz: verde hoja profundo `#14361f`, acento verde `#2e7d32`, naranja cosecha `#f28c28`, amarillo sol `#ffc857` y fondo crema `#faf7f0`. Los colores de los datos (mercados y frutas) no cambian.
- Portada con voz de exportadora: «Del huerto chileno a cada mercado del mundo», sección «Para nuestros productores» y botones «Contáctanos» (siguen ocultos sin `MARCA$contacto`).
- Pie: «Huerto Frutal · Exportadora de fruta fresca» a la izquierda y «Hecho por [logo] Inference» a la derecha, con el logo original de Inference (`logo_inference()`).
- Texto del panorama de la portada: «el primer mes de temporada sin datos observados» en vez de «el próximo mes en temporada» (el mes estimado suele ser uno ya transcurrido que Aduanas aún no publica).
- No obliga a re-descargar datos ni a re-entrenar el modelo.

### Descartado

Se probó cambiar la etiqueta de las tarjetas cuya serie no tiene dato en el último mes publicado por «Estimado · último dato observado: mes. AAAA» (PR #8) y se revirtió (PR #9): ocultaba el mes estimado, tomaba meses con envíos marginales (cereza a China: abril con 94 t) y hacía parecer falta de datos lo que es estacionalidad.

## Capabilities

### New Capabilities

### Modified Capabilities
- `dashboard-general`: identidad de marca de la exportadora y crédito de Inference en el pie; texto del panorama de la portada.

## Impact

- `R/config.R` (`MARCA`), `R/graficos.R` (`COLOR_MARCA`, `COLOR_ACENTO`, `COLOR_FONDO`), `R/inicio.R` (`logo_marca()`, `logo_inference()`), `app.R` (tema y pie), `modules/mod_inicio.R` (textos de la portada), `www/css/estilos.css` (variables de color).
