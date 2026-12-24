# Proposal

## Why

ODEPA era un complemento manual que nadie usaba: había que copiar a mano las cifras de cada boletín a un CSV. En dic-2026 se revisó qué ofrece ODEPA:

- El Boletín de fruta (cerca del día 25 de cada mes) trae un Excel «Exportaciones» con mes, país, código arancelario, toneladas y FOB. Sale unos 5 días antes que Aduanas en datos.gob.cl: octubre de 2026 salió el 25-nov en ODEPA y el 30-nov en Aduanas.
- En los meses que tienen ambas fuentes, los kilos son exactamente los mismos. El FOB coincide en los meses recientes. En los meses antiguos, en cambio, ODEPA trae el valor final con los IVV: coincide con el Banco Central (cereza ene-2025: ODEPA US$ 1.529 millones, Banco Central 1.539, declarado en Aduanas 1.896).
- La API de reportes de ODEPA (api-reportes.odepa.gob.cl) pide un token no documentado: no se usa.

Además, febrero de 2026 tenía dos filas con el país «ESPAÃ?A» (la «Ñ» viene dañada en el archivo de Aduanas: el byte C3 seguido de «?»), que caían en «Otros» en vez de España (111 t).

## What Changes

- `descargar_odepa()` (en `R/fuente_odepa.R`, llamada desde `scripts/01_descargar_aduanas.R`) busca el Boletín de fruta más reciente, descarga su Excel «Exportaciones» y deja en `data/raw/odepa/boletin_odepa.csv` (fuera de git) solo los meses posteriores al último de Aduanas. Si no hay ninguno, borra el archivo. Solo lo reescribe si cambia. Si ODEPA no responde, se conserva lo anterior y la actualización sigue.
- `actualizar_todo.R` copia al registro los mensajes de las fuentes (dólar, ODEPA, Banco Central, Eurostat). Antes solo iban a la consola, aunque CLAUDE.md pedía leer el origen del dólar en el registro.
- `scripts/01_descargar_aduanas.R` toma solo años como argumentos: con `actualizar_todo.R --forzar` veía «--forzar» y daba el aviso «NAs introducidos por coerción» (sin efecto en los datos).
- Se mantiene la carga manual de otros CSV/Excel en `data/raw/odepa/`.
- Países normalizados a mayúsculas sin tildes (`normalizar_pais()` en `R/config.R`) en Aduanas y en ODEPA. En Aduanas, la «Ñ» dañada (C3 seguido de «?») se lee como «N».
- La app dice «Datos de Aduanas hasta oct-2026 y de ODEPA hasta nov-2026» cuando el último mes viene solo de ODEPA, y nombra a ODEPA en las fuentes.
- **Obliga a re-procesar** el agregado de febrero de 2026 (borrar `data/processed/aduanas_mensual/aduanas_2026_02.csv` y volver a descargarlo) y a **re-entrenar**.

## Capabilities

### Modified Capabilities
- `complemento-odepa`: descarga automática del boletín; nombres de país normalizados.
- `ingesta-aduanas`: lectura de líneas UTF-8 y países normalizados.
- `actualizacion-publicacion`: la actualización también descarga ODEPA.
- `dashboard-general`: el pie y las notas distinguen los meses que vienen solo de ODEPA.

## Impact

- `R/fuente_odepa.R`, `R/fuente_aduanas.R`, `R/config.R`, `R/dataset.R`, `scripts/01_descargar_aduanas.R`, `scripts/actualizar_todo.R`, `app.R`, `modules/mod_inicio.R`, `modules/mod_prediccion.R`, `.gitignore`.
- Idea que queda pendiente (no es parte de este cambio): usar el FOB final de ODEPA por país, en vez del factor nacional del Banco Central por especie, para ajustar el precio. Está en «Pendiente» del README.
