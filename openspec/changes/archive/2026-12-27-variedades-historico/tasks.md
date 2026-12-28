# Tasks

## 1. Datos de ODEPA por variedad

- [x] 1.1 Tabla `VARIEDADES` en `R/config.R` (patrón de código → especie, variedad, orgánico) para manzana, pera, uva, durazno/nectarín, mandarina/clementina (con los códigos 0805.20.xx hasta 2016), arándano y kiwi; y `VARIEDAD_MIN = 0.01`
- [x] 1.2 `asignar_variedad(codigo)`: la variedad según la tabla; «Otras variedades» si el código no tiene fila
- [x] 1.3 `leer_excel_boletin_odepa()` devuelve también la serie por especie, variedad, país y mes, sin cambiar la serie por especie que ya devuelve
- [x] 1.4 `descargar_odepa()` guarda `data/raw/odepa_historico/variedades_odepa.csv` solo si su md5 cambia, dentro del mismo `tryCatch` (si ODEPA cae, queda el archivo anterior); comprobar que no entra en la huella de `actualizar_todo.R`
- [x] 1.5 `leer_variedades_odepa()`: asigna el mercado, junta en «Otras variedades» lo que no llega a `VARIEDAD_MIN` de su especie y marca los últimos `AJUSTE$meses_provisorio` meses como provisorios
- [x] 1.6 Generar el CSV desde el boletín vigente y comprobar su tamaño; agregarlo a git

## 2. Panel en el Histórico

- [x] 2.1 `cargar_estado()` en `app.R` lee la serie (`NULL` si falta) y la pasa a `mod_historico_server()`; sumar el CSV a `fechas_archivos()`
- [x] 2.2 Panel «Precio por variedad» en `modules/mod_historico.R`: una línea por variedad con los mercados y años elegidos, solo los meses con al menos 20 t, y los puntos provisorios con marcador hueco y el tooltip «provisorio, aún sin IVV»
- [x] 2.3 Tabla por temporada y variedad (toneladas, US$/kg, diferencia con la especie, marca de temporada con meses provisorios), de la más reciente a la más antigua
- [x] 2.4 Notas del panel: fuente ODEPA, no cambia con «Declarado en Aduanas»; en uva, que «Otras variedades» incluye las variedades nuevas; en cereza, ciruela, limón y palta, que el código no distingue variedades; sin CSV, que aún no hay datos
- [x] 2.5 Sumar `data/raw/odepa_historico/variedades_odepa.csv` a la lista de `scripts/publicar_shinyapps.R`

## 3. Pruebas y documentación

- [x] 3.1 `tests/test_app.R`: asignación de códigos (Royal Gala orgánica, clementina 2016, arándano orgánico), agrupación en «Otras variedades», meses provisorios, panel con y sin CSV, cereza sin apertura
- [x] 3.2 README (fuentes y Histórico) y la pestaña de metodología en `app.R`
- [x] 3.3 Correr `Rscript tests/test_app.R`: debe terminar con «app ok»

## Workflow follow-up

- `openspec validate variedades-historico`, y ya implementado, `openspec archive -y variedades-historico`
- Publicar y comprobar en la app en línea que el panel aparece (código 200 y panel visible)
