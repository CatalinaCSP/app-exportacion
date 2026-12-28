# Design

## Context

- El Excel «Exportaciones» del boletín de ODEPA ya se descarga en cada actualización (`descargar_odepa()`). `leer_excel_boletin_odepa()` lee `fecha`, `pais`, `codigo_producto`, `volumen_ton` y `valor_usd_fob` de todas las hojas, pero agrega por especie antes de devolver. El código se pierde ahí.
- En los meses con más de ~6 meses de antigüedad, el FOB de ODEPA es el valor final (con IVV). En los últimos 6 es casi el declarado.
- La app solo lee archivos. `cargar_estado()` en `app.R` arma el estado una vez y lo recarga cuando cambian las fechas de los archivos (`fechas_archivos()`). La competencia UE es el precedente de un dato opcional del Histórico: `imp` puede ser `NULL` y el panel lo dice.
- Revisión de los códigos del boletín (2015–2026): las aperturas útiles son variedad en manzana, pera y uva; durazno/nectarín; mandarina/clementina; y orgánico en arándano (13% del volumen) y kiwi (~2%). La cereza tiene 99% en un solo código.

## Goals / Non-Goals

**Goals:**
- Un dato nuevo, chico y en git, que se renueva con cada boletín sin re-entrenar.
- Un panel en el Histórico que responda «¿cuánto más o menos vale mi variedad que el promedio?».

**Non-Goals:**
- Usar la variedad en el modelo o en la pestaña Estimación. Si se hace, será un cambio aparte, con validación realista.
- El FOB declarado por variedad, que exigiría re-procesar los DUS por código (Aduanas hoy bloquea las descargas automáticas).
- El calibre, la vía de transporte y la región de origen.

## Decisions

1. **Fuente: solo ODEPA.** Trae el código y el valor final, y ya se descarga. Re-procesar 140 meses de Aduanas daría además el declarado por variedad, pero hoy datos.gob.cl lo bloquea y no aporta a la pregunta del productor, que es el valor liquidado.
2. **Tabla `VARIEDADES` en `R/config.R`:** patrón de código de 8 dígitos → especie, variedad y si es orgánico.
   - En manzana, pera y uva, la versión orgánica va con su variedad: Royal Gala orgánica cuenta como «Royal Gala».
   - En arándano y kiwi, la «variedad» es Orgánico o Convencional.
   - Los códigos sin fila en la tabla quedan en «Otras variedades».

   Alternativa descartada: deducir la variedad del texto «Producto» de ODEPA. El texto cambia entre boletines y trae «Las demás…».
3. **El archivo se guarda por país; la agrupación se hace al leerlo.**
   - `variedades_odepa.csv` guarda especie, variedad (de la tabla, sin el umbral de 1%), país, mes, kilos y FOB.
   - Al leerlo, `leer_variedades_odepa()` asigna el mercado con `asignar_mercado()` y junta en «Otras variedades» lo que no llega a 1% de la especie.
   - Así, si cambian `MERCADOS` o el umbral, no hay que re-descargar. El archivo queda con decenas de miles de filas, unos pocos MB; se comprobará el tamaño al implementarlo.
4. **Cuándo se reescribe el CSV:** se escribe en un temporal y se copia solo si su md5 cambia, como el complemento.
   - No entra en la huella de `actualizar_todo.R`, así que no re-entrena.
   - Va dentro del mismo `tryCatch` de `descargar_odepa()`: si ODEPA cae, queda el archivo anterior.
5. **El flag provisorio se calcula al leer:** los meses posteriores a `max(mes) %m-% months(AJUSTE$meses_provisorio)` son provisorios. Es la misma regla que en `factores_odepa()` y no se guarda en el archivo.
6. **En la app:**
   - `cargar_estado()` lee `var <- tryCatch(leer_variedades_odepa(), error = function(e) NULL)` y lo pasa a `mod_historico_server()`.
   - El CSV se suma a `fechas_archivos()` y a la lista de `scripts/publicar_shinyapps.R`.
   - El gráfico es highcharter: una serie por variedad. Los puntos provisorios van con marcador hueco y el tooltip lo dice.
   - La tabla es DT, ordenada por temporada descendente.
   - El panel reutiliza los filtros de especie, mercados y años; no agrega selectores.

## Risks / Trade-offs

- [ODEPA cambia los códigos o el formato del Excel] → La tabla manda; un código nuevo cae en «Otras variedades» y no rompe nada. `tests/test_app.R` comprueba que las variedades principales tengan filas.
- [En uva, «Otras variedades» es ~64% del volumen y mezcla las variedades nuevas] → La nota del panel lo dice; no se puede abrir con este dato.
- [Variedad × mercado chico con pocos kilos, precio ruidoso] → Solo se muestran los meses con al menos 20 t, igual que `LIMPIEZA$kilos_min_mes`.
- [El usuario compara el panel con el gráfico de arriba en modo «Declarado»] → La nota dice que el panel por variedad siempre es el FOB de ODEPA.

## Migration Plan

1. Implementar. Correr `scripts/actualizar_todo.R`, que crea el CSV desde el boletín vigente sin re-entrenar.
2. Correr `tests/test_app.R` y publicar. Comprobar en la app en línea que el panel aparece.
3. Rollback: revertir el PR. El CSV sobrante no lo lee nadie.
