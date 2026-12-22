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

1. `Rscript scripts/actualizar_todo.R`: descarga los meses nuevos de Aduanas, el dólar y las
   exportaciones de fruta del Banco Central (valor final, para el ajuste del precio). Si no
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

Aduanas publica cada mes con unos 2 meses de atraso: lo normal es que haya datos nuevos una
vez al mes. Para reentrenar aunque no haya datos nuevos: `actualizar_todo.R --forzar`.

## Git

Los cambios van en una rama nueva y se suben a GitHub; la usuaria hace el merge del PR en
`main`. Los datos procesados y los modelos (`data/processed/`, `models/`) están en git:
después de una actualización con datos nuevos aparecen modificados; preguntar antes de
hacer commit de ellos. El dólar (`data/raw/bcch/`, `data/processed/tipo_cambio_mensual.csv`)
y la competencia de Eurostat (`data/raw/eurostat/`) cambian en cada actualización aunque no
haya meses nuevos de Aduanas: preguntar también.

Antes de cada commit y cada push, comprobar la rama con `git branch --show-current`: la usuaria
puede cambiarla desde Positron entre un mensaje y otro. Nunca hacer commit ni push en `main`.
