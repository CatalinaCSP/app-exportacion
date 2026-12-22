# Proposal

## Why

Europa, Latinoamérica y Asia (otros) juntaban países con precios muy distintos: Países Bajos (31% de Europa) y Rusia, o Brasil (25% de Latinoamérica) y Argentina. Para un exportador, «Europa» no dice a cuánto se vende en Rotterdam ni en Londres.

## What Changes

- Los países con al menos 5% del volumen de su región (2023–2026) pasan a ser mercados propios:
  - Europa: Países Bajos, Reino Unido, España, Alemania e Italia.
  - Asia: India, Taiwán, Corea del Sur y Japón.
  - Latinoamérica: Brasil, Colombia, Ecuador, México y Argentina.
- El resto de cada región queda en «Europa (otros)», «Asia (otros)» y «Latinoamérica (otros)». Rusia (5,6% de Europa, menos que Italia) queda en «Europa (otros)», y Perú (5,7%) en «Latinoamérica (otros)».
- **Hong Kong sigue en China.** El plan proponía separarlo, pero recibe menos de 1% de lo que va a China: en cereza, entre 2.000 y 3.000 t por temporada hasta 2017-18 y menos de 1.000 desde entonces, contra cerca de 500.000 t a China. Su precio es parecido (2025-26: US$ 4,47 frente a 4,51). Como mercado propio casi no tendría meses utilizables.
- `REGION_MERCADO` y `region_de()` dan la región de cada mercado.
- Las listas de mercados ponen los grupos «(otros)» al final (`ordenar_mercados()`): un grupo de países sueltos no sirve como mercado principal. Sin esto, la tarjeta de la manzana mostraba «Latinoamérica (otros)»; ahora muestra Brasil.
- Pasa de 9 a 23 mercados. En el Histórico, el color sigue el orden de los mercados elegidos (`color_seleccion()`), así los que se comparan nunca comparten color.
- Umbral `kilos_min_mes` (20 t): se mantiene. Con los mercados por país deja fuera 0,04% del volumen (antes 0,02%). El panel pasa de 5.561 a 12.661 filas.
- **Obliga a re-entrenar.** No vuelve a descargar Aduanas: el caché guarda el país.

## Validación

Validación realista desde julio de 2017, contra el valor final, de mes actual en adelante:

| | Regiones | Países |
|---|---|---|
| Error del modelo | 14,0% | 14,7% |
| Valor final del año anterior | 15,6% | 16,3% |
| Cobertura del rango calibrado | 83% | 81% |

El error sube porque el precio de un país es más difícil de anticipar que el promedio de una región; a la regla del año anterior le pasa lo mismo, y la ventaja del modelo se mantiene en 1,6 puntos. El modelo gana a la regla simple en los 17 mercados nuevos. Los de más error son Argentina (24%, año anterior 28%) y Corea del Sur (18%, año anterior 18%).

## Capabilities

### Modified Capabilities
- `panel-mensual`: mercados por país y orden de los mercados.
- `dashboard-historico`: colores según la selección.

## Impact

- `R/config.R`, `R/graficos.R`, `R/inicio.R`, `modules/mod_historico.R`, `modules/mod_prediccion.R`, `app.R` (Acerca de), `tests/test_app.R`, `README.md`.
- Datos y modelos: `data/processed/dataset.rds`, `models/`.
