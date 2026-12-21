# Proposal

## Why

El FOB de los DUS es el que estima el exportador al embarcar; casi toda la cereza, el arándano, la uva, la ciruela y la palta van en consignación y el valor final llega meses después con el Informe de Variación de Valor (IVV). El Banco Central incorpora los IVV en la Balanza de pagos, con una serie mensual por producto para 8 de las 11 especies. Hasta ahora la app aprendía y se validaba contra lo declarado, así que su «error típico» y su «8 de cada 10 en el rango» medían qué tan bien adivinaba lo declarado, no lo liquidado: contra el valor final, el rango del modelo cubría solo 62% (cereza y uva, 45%).

## What Changes

- Nueva fuente `R/fuente_bcch_exportaciones.R`: baja la serie completa de las 8 especies (`ESPECIES$serie_bcch`) y solo reemplaza lo guardado si algún mes cambió más de 1%.
- Factor de ajuste por especie-mes (valor Banco Central / FOB declarado de todos los países), con factor de temporada en meses chicos, factor típico donde falta el dato o un mes provisorio es anómalo, y tope [0,5; 2] (`AJUSTE_BCCH`).
- El panel guarda tres precios: declarado, final (declarado × factor) y el que usa el modelo: el final en kiwi, manzana, pera y palta; el declarado en cereza, uva, ciruela y arándano (`AJUSTE_BCCH$entrena_ajustado`).
- Validación realista contra el valor final, sin información futura (los últimos 6 meses de cada origen usan el factor típico), desde julio de 2017 (56 orígenes, ~10 min).
- Rango calibrado por lado (un factor para P10 y otro para P90, con ancho mínimo de 5% de la mediana), contra el valor final.
- `actualizar_todo.R` reentrena también si el Banco Central revisó la serie («Ajuste Banco Central revisado»); CLAUDE.md lo documenta.
- App: Histórico con «Ajustado (valor final)» / «Declarado en Aduanas» y ambas columnas en la tabla; tarjetas, avisos, Modelo y Acerca de explican qué precio se usa en cada fruta.
- **Obliga a re-entrenar** (hecho con `actualizar_todo.R --forzar`). No re-descarga Aduanas.

## Comparación del modelo

Validación desde 2017 contra el valor final, de mes actual en adelante (46 orígenes con calibración móvil; error ponderado por volumen / % de valores finales dentro del rango):

| Enfoque | Error | Cobertura |
|---|---|---|
| Todo declarado (antes) | 14,4% | 62% |
| Todo ajustado | 16,1% | 77% |
| Mixto, rango contra el valor final (elegido) | 14,0% | 78–79% |
| Valor final del año anterior | 16,9% | — |

Por especie, el ajuste mejora kiwi (17,8% → 14,1%), pera (11,7% → 8,7%) y palta (17,0% → 15,2%) y empeora cereza (22% → 31%), uva (18% → 21%), ciruela y arándano: por eso estas aprenden de lo declarado. Modelo final: error hacia adelante 14,0% (año anterior: 15,6%), cobertura del rango 83%. Rango de cereza a China en enero 2027: US$ 2,81–8,69 (con un solo factor por rango quedaba en 0,00–7,52).

## Capabilities

### New Capabilities
- `ajuste-bcch`: serie del Banco Central, factor de ajuste, meses provisorios y precio para entrenar vs. valor final.

### Modified Capabilities
- `panel-mensual`: tres precios por especie-mercado-mes.
- `modelo-precio`: validación contra el valor final sin información futura; rango calibrado por lado.
- `dashboard-historico`: precio ajustado o declarado y tabla con ambos.
- `actualizacion-publicacion`: reentrenar ante revisiones del Banco Central.

## Impact

- `R/fuente_bcch_exportaciones.R` (nuevo), `R/config.R` (`ESPECIES$serie_bcch`, `AJUSTE_BCCH`), `R/dataset.R`, `R/validacion.R`, `scripts/02_descargar_tipo_cambio.R`, `scripts/04_entrenar_modelo.R`, `scripts/actualizar_todo.R`, `app.R`, `modules/`, `www/css/estilos.css`, `tests/test_app.R`, `README.md`, `CLAUDE.md`.
- Datos: `data/raw/bcch/exportaciones_fruta.csv` (nuevo), `data/processed/dataset.rds`, `models/`.
