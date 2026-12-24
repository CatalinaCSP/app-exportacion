# CLAUDE.md

Dashboard Shiny de precios FOB de exportación de fruta chilena. Ver README.md para el detalle.

## Entorno

- R 4.6.2 en `C:\Program Files\R\R-4.6.2\bin`. Si `Rscript` no se encuentra en la terminal,
  usar la ruta completa: `"/c/Program Files/R/R-4.6.2/bin/Rscript.exe"`.
- Correr todo desde la raíz del proyecto.
- App publicada: https://catalinacsp.shinyapps.io/precios-exportacion-fruta/ (cuenta
  `catalinacsp` ya configurada en `rsconnect` en este equipo).
- Credenciales del Banco Central (dólar observado) en `.Renviron` en la raíz (`BCCH_USER`,
  `BCCH_PASS`; plantilla en `.Renviron.example`). `.Renviron` está en `.gitignore`: nunca
  mostrar, copiar ni subir su contenido. Para comprobar que se cargan, mirar solo
  `nzchar(Sys.getenv("BCCH_USER"))`. El log debe decir "Tipo de cambio: API Banco Central";
  si dice "Uso mindicador.cl como respaldo", mostrar el motivo que aparece entre paréntesis.

## Marca

La marca visible es una exportadora ficticia, «Huerto Frutal» (`MARCA` en `R/config.R`).
Inference va solo como crédito «Hecho por Inference» en el pie: no volver a ponerla como
marca principal. Colores de la interfaz en `R/graficos.R` y en las variables de
`www/css/estilos.css` (cambiar ambos).

## "Actualiza todo" / "actualiza los datos y la app"

Significa actualizar los datos del dashboard y la app publicada, en este orden:

1. `Rscript scripts/actualizar_todo.R`: descarga los meses nuevos de Aduanas, los meses del
   Boletín de fruta de ODEPA que Aduanas aún no publica, el dólar y las exportaciones de fruta
   del Banco Central (valor final, para el ajuste del precio). Si no
   hay datos nuevos ni revisiones del Banco Central, termina en segundos sin reentrenar.
2. Leer el final de `logs/actualizacion_AAAAMM.log`:
   - "Sin meses nuevos de Aduanas ni cambios en ODEPA ni revisiones del Banco Central": no
     hace falta publicar. Decirle a la usuaria hasta qué mes hay datos.
   - "Modelo actualizado. Datos hasta AAAA-MM": seguir con el paso 3. Si antes dice "Ajuste
     Banco Central revisado", no hubo meses nuevos de Aduanas: el Banco Central corrigió el
     valor final de meses pasados. Decírselo a la usuaria.
   - "ERROR": no publicar; mostrar el error.
3. `Rscript tests/test_app.R`: debe terminar con "app ok". Si falla, no publicar.
4. `Rscript scripts/publicar_shinyapps.R`, y comprobar que la URL responde (código 200).

No significa actualizar paquetes de R ni hacer `git pull`, salvo que se pida.

Calendario: ODEPA publica el mes M cerca del día 25 del mes siguiente y Aduanas cerca del
último día de ese mes (octubre de 2026: ODEPA 25-nov, Aduanas 30-nov). Lo normal es que haya
datos nuevos dos veces al mes: primero el mes desde ODEPA y días después el mismo mes desde
Aduanas, que lo reemplaza. En ambos casos el log dice «Modelo actualizado» y hay que publicar.
Si el log dice «ODEPA no disponible», la actualización siguió sin ODEPA: decírselo a la usuaria.

Para reentrenar aunque no haya datos nuevos: `actualizar_todo.R --forzar`.

## Cambios al modelo

- Todo cambio al modelo se prueba primero con la validación realista contra una corrida de
  referencia con el mismo dataset (procedimiento en `experimentos/README.md`; ~30 min por
  corrida, en segundo plano). Se incorpora solo si baja el error total sin empeorar la
  cobertura (~80%); ±0,1 punto es ruido. Los resultados no están en git: `comparar.R` avisa si
  falta la referencia o quedó desactualizada y dice qué correr; hacerlo antes de comparar. Si no mejora, anotarlo en la tabla de
  `experimentos/README.md` y en «Probado y descartado» del README.
- Referencia actual (dic-2026): error 14,7%, regla del año anterior 16,3%, cobertura 81%.
- Ya probado y descartado, no repetir sin una idea nueva: Año Nuevo Chino, volumen supuesto
  con tendencia o último año, volumen de la competencia UE (Eurostat) como variable,
  variación interanual del último precio.
- Siguiente idea a probar: ajustar el precio con el valor final de ODEPA por especie-país-mes
  en vez del factor nacional del Banco Central (ver «Pendiente» del README y
  `experimentos/README.md`). Cambia contra qué se mide el error: rehacer la referencia.
- Contexto clave: el FOB de los DUS es provisorio (la fruta va en consignación). El modelo
  entrena con el valor final del Banco Central en kiwi, manzana, pera y palta, y con lo
  declarado en el resto (`AJUSTE_BCCH`); el error siempre se mide contra el valor final.
- Si cambia el modelo: `actualizar_todo.R --forzar`, `tests/test_app.R`, y preguntar antes
  del commit de `models/`.

## OpenSpec

Cada cambio de comportamiento va como cambio de OpenSpec (`openspec/changes/<nombre>`, en
español, con SHALL/MUST), se valida con `openspec validate <nombre>` y, ya implementado, se
archiva con `openspec archive -y <nombre>`; las specs vigentes están en `openspec/specs/`.
Un requisito MODIFIED debe repetir todos sus escenarios, no solo los que cambian.
Cambios solo de documentación o experimentos descartados no necesitan cambio de OpenSpec.

## Pendiente

Ver «Pendiente» al final del README (valor final de ODEPA por país para el modelo,
competencia en EE.UU. con clave del Census, Docker sin probar).

## Git

Los cambios van en una rama nueva y se suben a GitHub; la usuaria hace el merge del PR en
`main`. Los datos procesados y los modelos (`data/processed/`, `models/`) están en git:
después de una actualización con datos nuevos aparecen modificados; preguntar antes de
hacer commit de ellos. El dólar (`data/raw/bcch/`, `data/processed/tipo_cambio_mensual.csv`)
y la competencia de Eurostat (`data/raw/eurostat/`) cambian en cada actualización aunque no
haya meses nuevos de Aduanas: preguntar también.

Antes de cada commit y cada push, comprobar la rama con `git branch --show-current`: la usuaria
puede cambiarla desde Positron entre un mensaje y otro. Nunca hacer commit ni push en `main`.

Cada rama sale de `main` actualizado (`git pull` antes): no apilar PRs. Si una rama depende
de otra, esperar a que la usuaria haga el merge de la primera, porque aprueba los PRs seguidos
y uno apilado se fusiona en la rama base y no en `main`.

Al publicar, `scripts/publicar_shinyapps.R` sube una lista fija de archivos: si se agrega un
archivo de datos que la app lee, sumarlo a esa lista y comprobarlo en la app en línea.
