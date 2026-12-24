## 1. ODEPA automático

- [x] 1.1 Revisar qué publica ODEPA y compararlo con Aduanas y el Banco Central (fechas, kilos, FOB)
- [x] 1.2 `buscar_boletin_odepa()`, `leer_excel_boletin_odepa()` y `descargar_odepa()`; llamarla desde `scripts/01_descargar_aduanas.R`
- [x] 1.3 `boletin_odepa.csv` en `.gitignore`; solo se reescribe si cambia
- [x] 1.4 Textos de la app: fuentes y «Datos de Aduanas hasta … y de ODEPA hasta …»

## 2. Países con tildes en Aduanas

- [x] 2.1 `normalizar_pais()`; la «Ñ» dañada (C3 + «?») se lee como «N»
- [x] 2.2 Re-procesar febrero de 2026 y comprobar que España ya no aparece en «Otros»

## 3. Cierre

- [x] 3.1 README, CLAUDE.md y `openspec/config.yaml` al día
- [x] 3.2 `Rscript scripts/actualizar_todo.R --forzar`
- [x] 3.3 `Rscript tests/test_app.R` termina con "app ok"
