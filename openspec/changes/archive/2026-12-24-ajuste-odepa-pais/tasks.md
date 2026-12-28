# Tasks

## 1. Datos de ODEPA

- [x] 1.1 `leer_excel_boletin_odepa()` lee todas las hojas del Excel (2015 en adelante)
- [x] 1.2 `descargar_odepa()` guarda la serie completa en `data/raw/odepa_historico/valor_final_odepa.csv` si hubo revisiones relevantes (`revision_relevante()`), además del complemento
- [x] 1.3 `leer_odepa_historico()`

## 2. Ajuste

- [x] 2.1 `AJUSTE` en `R/config.R` (`k_mercado_musd`; `entrena_ajustado` con mandarina y durazno); quitar `ESPECIES$serie_bcch`
- [x] 2.2 `factores_odepa()` y `completar_factores_tipicos()` en `R/dataset.R`; `construir_dataset()` guarda `factor`, `factor_nacional` y `ajuste` («ODEPA», «Factor típico» o «Sin ajuste»)
- [x] 2.3 `simular_ajuste_en()` por mercado en `R/validacion.R`
- [x] 2.4 Comprobar que el dataset y la simulación reproducen exactamente la variante validada (`experimentos/ajuste_odepa_pais.R`, modo C)

## 3. Banco Central

- [x] 3.1 Quitar `R/fuente_bcch_exportaciones.R`, `data/raw/bcch/exportaciones_fruta.csv` y su descarga en `scripts/02`
- [x] 3.2 `actualizar_todo.R`: huella con el md5 de la serie de ODEPA; «Ajuste ODEPA revisado»

## 4. App y pruebas

- [x] 4.1 Textos de `app.R` y `modules/` (ODEPA, todas las frutas ajustadas, ajuste típico en los últimos meses)
- [x] 4.2 `tests/test_app.R`: factor por mercado, últimos meses con factor típico, simulación sin información futura, textos

## 5. Cierre

- [x] 5.1 Reentrenar y comprobar que la validación da lo de la variante C (error 17,5%, cobertura ~80%)
- [x] 5.2 README, CLAUDE.md, `experimentos/README.md`, `openspec/config.yaml`
