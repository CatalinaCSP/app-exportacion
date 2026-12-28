# Proposal

## Why

El rango de la cereza a China en su mes peak no servía para decidir: enero 2027 aparecía entre US$ 3,53 y 13,51/kg (US$ 18–68 por caja de 5 kg), y noviembre llegaba a US$ 21,48. La causa está en la calibración:
- En enero el modelo da un rango muy angosto (±14%), pero el error real es de ~30%.
- Para cubrirlo, el factor del lado alto de la cereza a China llegó a 9,38, que se aplica a todos sus meses.
- En los meses que ya parten anchos (noviembre), el resultado es absurdo.

El ancho mínimo desde el que se calibra cada lado (5% de la mediana) era demasiado chico.

Comparación sobre la validación realista guardada (dic-2026), calibrando con la primera mitad de los orígenes y evaluando en la segunda, ponderada por kilos:

| Ancho mínimo | Cobertura | Rango mediano de cereza a China (relativo a su mediana) | Meses «muy inciertos» |
|---|---|---|---|
| 5% (actual) | 75,0% | 1,72 | 5,0% |
| **20%** | **79,6%** | **1,08** | **2,6%** |
| 25% | 85,0% | 1,14 | 1,8% |

Con 20% la cobertura llega al objetivo de 80%, el rango de la cereza a China se angosta casi a la mitad con la misma cobertura y los «muy inciertos» bajan a la mitad. Con 25% la cobertura se pasa del objetivo con rangos más anchos.

La cereza a China en enero sigue cubriendo ~42% en esas temporadas (el auge de 2023-24 y el desplome de 2024-25) con cualquier ancho mínimo, y la app ya avisa que ese mercado es menos confiable.

## What Changes

- El ancho mínimo de cada lado del rango, antes de calibrar, pasa de 5% a 20% de la mediana.
- Efectos:
  - **Cereza a China, enero 2027:** US$ 3,53–13,51 → 3,37–8,21.
  - **Uva a EE.UU., enero 2027:** 1,53–4,30 → 1,29–2,78.
  - **Meses «muy inciertos»:** 61 → 32 de 1.723 pronósticos.
- La mediana (valor central) no cambia: el error del modelo sigue en 17,5%.
- Hay que re-entrenar con el mismo dataset (`scripts/04_entrenar_modelo.R`), porque la calibración y las cifras de cobertura se guardan en `models/`. No hay que re-descargar datos.

## Capabilities

### New Capabilities

### Modified Capabilities
- `modelo-precio`: en el requisito «Rangos calibrados», el ancho mínimo de cada lado pasa de 5% a 20% de la mediana.

## Impact

- `R/validacion.R` (`semiancho()`, `factores_rango()`, `aplicar_factores()`).
- `models/modelo.rds` y `models/pronosticos.rds` (re-entrenados; preguntar antes del commit).
- `tests/test_app.R`, README, `experimentos/README.md`, el comentario de `VISIBLE` en `R/config.R` y CLAUDE.md (referencia).
