# Proposal

## Why

El FOB que declaran los DUS es provisorio: casi toda la fruta va en consignación y el valor final llega meses después con los Informes de Variación de Valor (IVV). Hasta ahora el precio se ajustaba con la serie de exportaciones del Banco Central, que es **nacional por especie**: un mismo factor para todos los mercados de una fruta en un mes, y nada para durazno, mandarina ni limón, que no tienen serie.

El Excel «Exportaciones» del Boletín de fruta de ODEPA trae, desde 2015, el FOB por especie, país y mes. Se revisó en dic-2026:

- Los kilos son los mismos de Aduanas (99% de las filas idénticas).
- En los meses con más de ~6 meses, el FOB ya incorpora los IVV. Por temporada suma casi exactamente lo mismo que el Banco Central (cereza 2024-25: ODEPA 0,862 del declarado, Banco Central 0,867). Las diferencias mes a mes se deben a que reparten los IVV entre meses de otra forma.
- En los últimos ~6 meses, ODEPA todavía no tiene los IVV y su FOB es casi el declarado.

Validación realista (56 orígenes desde jul-2017, datos hasta oct-2026), con el error medido en todas las corridas contra el valor final de ODEPA por mercado:

| Corrida | Error | Cobertura |
|---|---|---|
| Modelo anterior (factor nacional en kiwi, manzana, pera y palta) | 17,98% | 80,2% |
| Factor del mercado en esas 4 especies | 17,78% | 79,6% |
| Factor del mercado en las 11 especies | 18,52% (cereza 25% → 32%) | 80,1% |
| **Factor del mercado en esas 4, más mandarina y durazno** | **17,53%** | **80,0%** |

En la variante elegida, palta baja de 21,3% a 18,1% y mandarina de 19,9% a 16,9%. La regla «año anterior» queda en 19,75% en todas las corridas. El error publicado sube de 14,7% a ~17,5% porque la vara es más exigente: el valor final de cada mercado en vez del promedio nacional.

## What Changes

- **Valor final por mercado.** `descargar_odepa()` guarda, además del complemento, la serie completa por especie-país-mes en `data/raw/odepa_historico/valor_final_odepa.csv` (en git). Solo la reescribe si algún especie-mes cambió más que la tolerancia o si hay meses nuevos.
- **Factor por especie-mercado-mes** (`factores_odepa()` en `R/dataset.R`):
  - **Nacional:** el cociente ODEPA / declarado de todos los países, con las reglas que tenía el Banco Central (temporada si el mes es chico).
  - **Del mercado:** (FOB ODEPA + K × nacional) / (FOB declarado + K), con K = US$ 1 millón.
  - **Últimos 6 meses del boletín:** se usa el factor típico, la mediana del mismo mes en los 3 años previos en ese mercado o, si no hay, la nacional.
  - **Tope:** [0,5; 2].
- **Qué precio aprende el modelo.** Aprende del valor final en kiwi, manzana, pera, palta, mandarina y durazno y nectarín (`AJUSTE$entrena_ajustado`). En cereza, uva, ciruela, arándano y limón aprende del declarado, pero el rango y el error se miden contra el valor final.
- **Validación realista.** `simular_ajuste_en()` usa el factor típico por mercado en los meses sin valor final en cada origen.
- **Se deja de usar la serie de exportaciones del Banco Central.** Se eliminan `R/fuente_bcch_exportaciones.R`, `data/raw/bcch/exportaciones_fruta.csv` y `ESPECIES$serie_bcch`. `AJUSTE_BCCH` pasa a llamarse `AJUSTE`. El dólar sigue viniendo del Banco Central.
- **Actualización.** La huella de `actualizar_todo.R` usa el md5 de la serie de ODEPA. Si solo cambió esa serie, el registro dice «Ajuste ODEPA revisado».
- **Textos de la app.** El ajuste es con el valor final de ODEPA en cada mercado, ahora en todas las frutas, y los últimos meses usan un ajuste típico.

## Impact

- **Specs:**
  - `ajuste-bcch`: se elimina.
  - `ajuste-valor-final`: nueva.
  - Cambian `complemento-odepa`, `actualizacion-publicacion`, `panel-mensual`, `modelo-precio`, `dashboard-estimacion` y `dashboard-general`.
- **Código:**
  - `R/config.R`, `R/dataset.R`, `R/validacion.R`, `R/fuente_odepa.R`
  - `scripts/01`, `scripts/02`, `scripts/actualizar_todo.R`
  - `app.R`, `modules/`, `tests/test_app.R`
- **Datos:** nuevo `data/raw/odepa_historico/valor_final_odepa.csv`. Se reentrena el modelo, y cambia la referencia de los experimentos.
