# Proposal

## Why

El dashboard mostraba solo a Chile. Para un exportador, el precio depende también de cuánto mandan los competidores en el mismo momento: Perú en arándano y palta, Sudáfrica en uva, pera y cítricos, Nueva Zelanda en kiwi. En la etapa 5 se encontró una fuente pública y sin clave, Eurostat.

## What Changes

- Nueva fuente `R/fuente_eurostat.R`: importaciones mensuales de la UE (27 países) por país de origen de fuera de la UE, desde 2015, para las 11 especies (toneladas y valor en euros). Se baja en ~40 s junto con el dólar (`scripts/02_descargar_tipo_cambio.R`); si Eurostat no responde, se conservan los datos guardados. No obliga a reentrenar.
- Histórico: panel «Competencia en la Unión Europea», con toneladas por origen y precio por origen (€/kg) de los 5 principales orígenes más Chile.
- Límites, explicados en la app:
  - el precio es el valor de aduana en euros (CIF), comparable entre orígenes y no con el FOB chileno;
  - no incluye al Reino Unido;
  - la cereza casi no va a Europa (unas 3.200 t al año): su competencia está en China, que Eurostat no cubre.
- Para Estados Unidos, la API de comercio exterior del Census pide una clave gratuita: queda para después.
- **No se usa en el modelo.** Probar el volumen de los competidores como variable requiere otra validación; queda propuesto.

## Capabilities

### New Capabilities
- `competencia-ue`: descarga y lectura de las importaciones de la UE por origen.

### Modified Capabilities
- `dashboard-historico`: panel de competencia.

## Impact

- `R/fuente_eurostat.R` (nuevo), `scripts/02_descargar_tipo_cambio.R`, `app.R`, `modules/mod_historico.R`, `tests/test_app.R`, `README.md`, `CLAUDE.md`.
- Datos: `data/raw/eurostat/importaciones_ue.csv` (nuevo, ~880 KB).
