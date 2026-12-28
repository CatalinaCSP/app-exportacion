# Proposal

## Why

Revisión de lectura en un celular (390 px de ancho, dic-2026):

- En uva de mesa, el aviso de Estimación tenía 4 párrafos y unas 140 palabras antes del precio.
- La tabla «Referencia por variedad» era más ancha que la pantalla: su encabezado se cortaba.
- La página medía 431 px de ancho en 390: la marca y el botón del menú no cabían en la barra, y toda la página se desplazaba hacia el lado.
- La portada decía «nuestros productores», como si la marca de demostración tuviera productores reales.

## What Changes

- **Avisos de Estimación** más cortos, una idea por línea (ajuste, sesgo, mercado incierto, plazo). La explicación larga del ajuste queda en la ayuda de las tarjetas de Inicio.
- **Referencia por variedad:** tres columnas (variedad, premio, precio de referencia). El premio de todos los mercados se marca con un asterisco explicado en la nota, en vez de la columna «Premio de». La tabla se desplaza dentro del panel si no cabe, y el precio no se parte en dos líneas.
- **Celulares:** en pantallas de menos de 576 px, la barra usa menos margen y oculta el subtítulo de la marca, para que nada se salga del ancho.
- **Portada:** sin «nuestros productores»; la sección se llama «Para productores y exportadores».

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `dashboard-estimacion`: se modifica «Referencia por variedad» (asterisco en vez de la columna de fuente) y se agrega «Avisos breves».
- `dashboard-general`: se agrega «Lectura en celulares».

## Impact

- `modules/mod_prediccion.R`, `modules/mod_inicio.R`, `R/dataset.R` (`texto_ajuste_corto()`), `www/css/estilos.css`, `tests/test_app.R`.
