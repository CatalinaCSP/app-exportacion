# Proposal

## Why

Hoy cada especie es un solo promedio. Entre variedades de una misma fruta el precio difiere 15–45%, del mismo orden que el error del modelo: en 2025, pera Coscia 1,27 US$/kg y Abate Fetel 0,98; manzana Fuji 1,21 y Royal Gala 1,03; arándano orgánico 6,78 y convencional 4,67. Un productor de una variedad concreta necesita su referencia para conversar su liquidación. El Boletín de fruta de ODEPA, que ya se descarga, trae cada código arancelario por separado, y el código chileno distingue variedades en manzana, pera y uva, durazno de nectarín, mandarina de clementina y orgánico de convencional.

Ahora conviene porque no necesita Aduanas: datos.gob.cl está respondiendo a las descargas automáticas con un desafío anti-bots (dic-2026), y re-procesar los DUS por código no es viable hoy.

## What Changes

- Al descargar el boletín de ODEPA, además de la serie por especie, se guarda una serie por **variedad** (agrupación de códigos arancelarios) × mercado × mes, con kilos y FOB. Es el valor final, salvo en los últimos 6 meses del boletín, que aún no tienen los Informes de Variación de Valor (IVV) y se marcan como provisorios.
- En `R/config.R`, una tabla de qué código corresponde a qué variedad por especie. Las variedades con menos de 1% del volumen de su especie se agrupan en «Otras».
- En la pestaña **Histórico**, para las especies con apertura, un panel nuevo, «Precio por variedad», con:
  - el precio FOB mensual de cada variedad en los mercados y años elegidos;
  - una tabla por temporada con las toneladas, el US$/kg y la diferencia de cada variedad con el promedio de la especie.
- En cereza, ciruela, limón y palta, el panel dice que el código arancelario no distingue variedades.
- **Sin cambios al modelo:** no se re-entrena ni se re-descarga Aduanas. Al no existir aún la serie por variedad, la primera actualización la crea desde el boletín vigente; la serie por variedad no entra en la huella que decide si se re-entrena.

## Capabilities

### New Capabilities
- `precio-variedad`: la serie de precio y volumen por variedad desde el boletín de ODEPA (qué códigos forman cada variedad, cómo se guarda, cuándo se reescribe y qué meses son provisorios).

### Modified Capabilities
- `dashboard-historico`: se agrega el requisito del panel «Precio por variedad».

## Impact

- `R/config.R`: tabla `VARIEDADES` (patrón de código → especie, variedad, orgánico).
- `R/fuente_odepa.R`: `leer_excel_boletin_odepa()` también devuelve la serie por código; `descargar_odepa()` guarda `data/raw/odepa_historico/variedades_odepa.csv` (~32 mil filas, ~1,5 MB, en git).
- `modules/mod_historico.R` y `app.R` (carga del estado): el panel nuevo.
- `scripts/publicar_shinyapps.R`: sumar el CSV nuevo a la lista de archivos.
- `tests/test_app.R`: comprobar que el panel se arma con y sin el CSV.
- No obliga a re-descargar Aduanas ni a re-entrenar el modelo.
