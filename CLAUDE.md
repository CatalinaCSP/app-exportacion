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

1. `Rscript scripts/actualizar_todo.R`: descarga los meses nuevos de Aduanas, el Boletín de
   fruta de ODEPA (el valor final por país, para el ajuste del precio, y los meses que Aduanas
   aún no publica), el dólar y Eurostat. Si no hay datos nuevos ni revisiones de ODEPA,
   termina en segundos sin reentrenar.
2. Leer el final de `logs/actualizacion_AAAAMM.log`:
   - "Sin meses nuevos de Aduanas ni cambios en ODEPA": no hace falta publicar. Decirle a la
     usuaria hasta qué mes hay datos.
   - "Modelo actualizado. Datos hasta AAAA-MM": seguir con el paso 3. Si antes dice "Ajuste
     ODEPA revisado", no hubo meses nuevos: ODEPA corrigió el valor final de meses pasados.
     Decírselo a la usuaria.
   - "ERROR": no publicar; mostrar el error.
3. `Rscript tests/test_app.R`: debe terminar con "app ok". Si falla, no publicar.
4. `Rscript scripts/publicar_shinyapps.R`, y comprobar que la URL responde (código 200).

No significa actualizar paquetes de R ni hacer `git pull`, salvo que se pida.

Calendario: ODEPA publica el mes M cerca del día 25 del mes siguiente y Aduanas cerca del
último día de ese mes (octubre de 2026: ODEPA 25-nov, Aduanas 30-nov). Lo normal es que haya
datos nuevos dos veces al mes: primero el mes desde ODEPA y días después el mismo mes desde
Aduanas, que lo reemplaza. En ambos casos el log dice «Modelo actualizado» y hay que publicar.
Si el log dice «ODEPA no disponible», la actualización siguió sin el mes adelantado y con el
valor final guardado: decírselo a la usuaria.

Si el log dice «Aduanas no disponible: AAAA-MM (motivo)», ese mes no se pudo bajar (desde
dic-2026 datos.gob.cl bloquea las descargas automáticas con un desafío anti-bots; no intentar
saltarlo). La actualización siguió con ODEPA. Pasarle a la usuaria el enlace del log para que
baje el `.rar` desde el navegador y lo deje en `data/raw/aduanas/`; después volver a correr
`actualizar_todo.R`, que lo procesa y no lo vuelve a bajar.

Para reentrenar aunque no haya datos nuevos: `actualizar_todo.R --forzar`.

## Cambios al modelo

- Todo cambio al modelo se prueba primero con la validación realista contra una corrida de
  referencia con el mismo dataset (procedimiento en `experimentos/README.md`; ~30 min por
  corrida, en segundo plano). Se incorpora solo si baja el error total sin empeorar la
  cobertura (~80%); ±0,1 punto es ruido. Los resultados no están en git: `comparar.R` avisa si
  falta la referencia o quedó desactualizada y dice qué correr; hacerlo antes de comparar. Si no mejora, anotarlo en la tabla de
  `experimentos/README.md` y en «Probado y descartado» del README.
- Referencia actual (dic-2026, contra el valor final de ODEPA por mercado): error 17,5%, regla
  del año anterior 19,8%, cobertura 82% (rango calibrado desde un ancho mínimo de 20% de la
  mediana, `RANGO_PISO`). (Hasta dic-2026 se medía contra el valor final
  nacional del Banco Central: 14,7%; no comparar cifras de una vara con la otra.)
- Ya probado y descartado, no repetir sin una idea nueva: Año Nuevo Chino, volumen supuesto
  con tendencia o último año, volumen de la competencia UE (Eurostat) como variable,
  variación interanual del último precio, valor final en las 11 especies (cereza empeora), valor final en uva o en ciruela por separado
  (error igual; corrige el sesgo del valor central pero en uva baja la cobertura).
- El volumen de Chile no anticipa el precio (dic-2026: −0,07 entre cambios de volumen y de precio
  de temporadas completas; +0,12 entre los tres primeros meses y el precio del resto). Por eso el
  «Avance de la temporada» de Estimación (`R/temporada.R`, `INICIO_TEMPORADA`) es solo contexto:
  no presentarlo como señal de precio.
- No hay una idea en curso. Ajustar con el valor final de ODEPA por mercado ya se incorporó
  (dic-2026).
- Contexto clave: el FOB de los DUS es provisorio (la fruta va en consignación). El valor
  final viene de ODEPA por especie-mercado-mes (`factores_odepa()`; el Banco Central ya no se
  usa para esto). El modelo entrena con él en kiwi, manzana, pera, palta, mandarina y
  durazno, y con lo declarado en el resto (`AJUSTE`); el error siempre se mide contra el
  valor final.
- Si cambia el modelo: `actualizar_todo.R --forzar`, `tests/test_app.R`, y preguntar antes
  del commit de `models/`.

## OpenSpec

Cada cambio de comportamiento va como cambio de OpenSpec (`openspec/changes/<nombre>`, en
español, con SHALL/MUST), se valida con `openspec validate <nombre>` y, ya implementado, se
archiva con `openspec archive -y <nombre>`; las specs vigentes están en `openspec/specs/`.
Un requisito MODIFIED debe repetir todos sus escenarios, no solo los que cambian.
Cambios solo de documentación o experimentos descartados no necesitan cambio de OpenSpec.

## Pendiente

Ver «Pendiente» al final del README (competencia en EE.UU. con clave del Census, precios
mayoristas en EE.UU. del USDA con clave de MyMarketNews, Docker sin probar). La usuaria no pudo
sacar la clave del USDA (dic-2026): no pedírsela de nuevo salvo que ella lo proponga.

## Git

Los cambios van en una rama nueva y se suben a GitHub; la usuaria hace el merge del PR en
`main`. Los datos procesados y los modelos (`data/processed/`, `models/`) están en git:
después de una actualización con datos nuevos aparecen modificados; preguntar antes de
hacer commit de ellos. El dólar (`data/raw/bcch/`, `data/processed/tipo_cambio_mensual.csv`)
y la competencia de Eurostat (`data/raw/eurostat/`) cambian en cada actualización aunque no
haya meses nuevos de Aduanas, y el valor final y la serie por variedad de ODEPA (`data/raw/odepa_historico/`) cambian
con cada boletín que trae revisiones: preguntar también.

Antes de cada commit y cada push, comprobar la rama con `git branch --show-current`: la usuaria
puede cambiarla desde Positron entre un mensaje y otro. Nunca hacer commit ni push en `main`.

Cada rama sale de `main` actualizado (`git pull` antes): no apilar PRs. Si una rama depende
de otra, esperar a que la usuaria haga el merge de la primera, porque aprueba los PRs seguidos
y uno apilado se fusiona en la rama base y no en `main`.

Al publicar, `scripts/publicar_shinyapps.R` sube una lista fija de archivos: si se agrega un
archivo de datos que la app lee, sumarlo a esa lista y comprobarlo en la app en línea.
