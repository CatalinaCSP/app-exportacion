# Tasks

## 1. Calibración

- [x] 1.1 `RANGO_PISO = 0.20` en `R/config.R` (con la comparación de la validación) y usarlo por defecto en `semiancho()`, `factores_rango()` y `aplicar_factores()`
- [x] 1.2 Re-entrenar con el mismo dataset (`Rscript scripts/04_entrenar_modelo.R`) y comprobar que el error sigue en 17,5%, la cobertura fuera de muestra ~80% y que la cereza a China en enero 2027 queda cerca de US$ 3,4–8,2

## 2. Pruebas y documentación

- [x] 2.1 `tests/test_app.R`: el modelo guarda `piso` 0,20; un lado casi nulo se ensancha desde el 20%; la mediana no cambia
- [x] 2.2 README («Modelo»), `experimentos/README.md` (tabla), el comentario de `VISIBLE` en `R/config.R` y CLAUDE.md (referencia de cobertura)
- [x] 2.3 Correr `Rscript tests/test_app.R`: debe terminar con «app ok»

## Workflow follow-up

- `openspec validate rango-piso`, preguntar antes del commit de `models/`, `openspec archive -y rango-piso`, publicar
