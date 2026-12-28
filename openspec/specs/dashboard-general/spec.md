# dashboard-general Specification

## Purpose
Comportamiento común del dashboard: arranque, navegación, marca, portada, pie de página e información sobre fuentes y limitaciones.

## Requirements

### Requirement: Arranque sin datos
Si falta el dataset o el modelo, la app SHALL mostrar una página con los comandos para generarlos en lugar de las pestañas, y MUST NOT fallar.

#### Scenario: Primera ejecución
- **WHEN** se inicia la app sin `dataset.rds` o sin `modelo.rds`
- **THEN** se muestra la página "Faltan los datos o el modelo" con las instrucciones

### Requirement: Solo lectura
La app MUST NOT descargar datos ni entrenar el modelo; SHALL usar solo el dataset, el modelo y los pronósticos ya generados, y SHALL volver a leerlos cuando cambien en disco, sin reiniciarse.

#### Scenario: Inicio de la app
- **WHEN** se inicia el dashboard
- **THEN** no se hacen descargas ni entrenamientos; los datos mostrados son los de la última actualización

#### Scenario: Datos nuevos con la app en marcha
- **WHEN** la actualización mensual deja un `modelo.rds` nuevo mientras la app está en ejecución
- **THEN** la siguiente visita usa los datos y el modelo nuevos, y no se reutilizan predicciones cacheadas del modelo anterior

#### Scenario: Archivo a medio escribir
- **WHEN** leer los archivos nuevos falla
- **THEN** la app sigue mostrando los datos anteriores

### Requirement: Navegación
La app SHALL tener las pestañas Inicio, Estimación, Histórico, Modelo y Acerca de.

#### Scenario: Pestañas disponibles
- **WHEN** hay dataset y modelo
- **THEN** se muestran las pestañas Inicio, Estimación, Histórico, Modelo y Acerca de

### Requirement: Fuentes y vigencia
La app SHALL mostrar en el pie de página las fuentes, el último mes con datos y la fecha de entrenamiento del modelo. En "Acerca de" SHALL mostrar qué se estima, las fuentes y las precauciones de interpretación:
- que el FOB es el declarado al embarque y en consignación puede diferir mucho del valor final (IVV);
- que el valor final viene de ODEPA por mercado y que sus últimos meses usan un ajuste típico;
- que el FOB no es el retorno al productor;
- que es un promedio por especie;
- que el rango no anticipa shocks nuevos.

Si los últimos meses vienen solo de ODEPA, el pie y las notas SHALL indicar hasta qué mes hay datos de Aduanas y hasta cuál de ODEPA.

#### Scenario: Pie de página
- **WHEN** el último dato es de octubre de 2026
- **THEN** el pie indica las fuentes (ODEPA con el valor final por país, y el Banco Central solo con el dólar), "Datos de Aduanas hasta" ese mes y la fecha de entrenamiento

#### Scenario: Último mes solo de ODEPA
- **WHEN** Aduanas tiene datos hasta octubre de 2026 y ODEPA hasta noviembre de 2026
- **THEN** el pie, la portada y la pestaña de estimación dicen «Datos de Aduanas hasta oct 2026 y de ODEPA hasta nov 2026»

#### Scenario: Acerca de
- **WHEN** se abre la pestaña Acerca de
- **THEN** explica que el FOB declarado no es el precio liquidado, con la diferencia típica frente al valor final por especie; que el error y el rango se miden contra el valor final de cada mercado; y que el FOB no es el retorno al productor

### Requirement: Portada honesta
La portada SHALL presentar el dashboard como precio FOB declarado de referencia con rangos, y sus cifras de desempeño MUST salir de la validación realista (error típico hacia adelante, junto al de suponer el precio del año anterior, y cobertura del rango fuera de muestra), no de la validación de 1 mes con volumen real. La portada MUST NOT prometer más de lo que muestran los datos.

#### Scenario: Cifras de la portada
- **WHEN** se re-entrena el modelo
- **THEN** las cifras de la portada se actualizan con la nueva validación realista y el error típico se muestra junto al de suponer el precio del año anterior

#### Scenario: Servicios
- **WHEN** se abre la portada
- **THEN** la sección para productores dice «Referencia para conversar tu liquidación», aclara que lo recibido es el FOB menos comisión, embalaje, frío y materiales, y que la actualización llega con unos 2 meses de atraso

#### Scenario: Frases que prometen de más
- **WHEN** se abre la portada
- **THEN** no aparecen «lo que realmente ocurrió», «Tu liquidación frente al mercado» ni «Datos al día»

### Requirement: Identidad de marca
La app SHALL presentarse con la marca de la exportadora definida en `MARCA` (nombre, subtítulo y logo en la barra superior y en el título de la pestaña), con la paleta verde, naranja y crema de la interfaz. Inference MUST aparecer solo como crédito en el pie («Hecho por» con su logo), no como marca principal. Mientras `MARCA$demostracion` sea `TRUE`, el pie SHALL decir que la marca es de demostración.

#### Scenario: Barra superior y pie
- **WHEN** se abre el dashboard
- **THEN** la barra superior muestra el logo y el nombre de `MARCA$nombre` (hoy «Huerto Frutal»), y el pie muestra «Huerto Frutal · Exportadora de fruta fresca», «Huerto Frutal es una marca de demostración» y «Hecho por Inference» con el logo de Inference

### Requirement: Panorama de la portada
La portada SHALL mostrar una tarjeta por fruta con el precio FOB de referencia de su mercado principal para el mes peak de la temporada en curso o la siguiente, indicando ese mes como «mes AAAA · mes peak · estimado», con su rango probable y la comparación con el mismo mes del año anterior.

El mes peak SHALL ser el de más volumen supuesto de la primera temporada (meses seguidos que no son de envíos marginales) que llegue a `VISIBLE$frac_destacado` del volumen del mes de más volumen de esa especie-mercado. La tarjeta MUST NOT mostrar un mes anterior al mes actual ni un mes de envíos marginales. Si el rango es muy incierto, SHALL decir «Rango muy incierto» en vez de los números. El mini-gráfico MUST NOT mostrar los meses de envíos marginales.

La tarjeta SHALL decir cómo se obtiene el precio:
- «FOB ajustado · valor final ODEPA» si la especie aprende del valor final;
- «Valor central declarado · rango según valor final» si aprende de lo declarado.

La tarjeta MUST NOT decir «FOB declarado provisorio»: todas las especies tienen valor final.

#### Scenario: Cereza en su mes peak
- **WHEN** hoy es diciembre de 2026, el último dato es de octubre de 2026 y la cereza a China manda en noviembre cerca de 3% del volumen de enero
- **THEN** la tarjeta de la cereza dice «ene 2027 · mes peak · estimado» y no muestra noviembre

#### Scenario: Fruta con temporada lejana
- **WHEN** el último dato publicado es de octubre de 2026 y el kiwi a Europa está fuera de temporada hasta marzo, con su mes de más volumen en mayo
- **THEN** la tarjeta del kiwi dice «may 2027 · mes peak · estimado» y compara con mayo de 2026

#### Scenario: Temporada en curso que solo tiene la cola
- **WHEN** a la manzana a Latinoamérica solo le quedan noviembre y diciembre de la temporada en curso, con menos de la mitad del volumen de su mes peak
- **THEN** la tarjeta muestra el mes de más volumen de la temporada siguiente (julio de 2027)

#### Scenario: Mes que ya pasó
- **WHEN** hoy es diciembre de 2026 y noviembre de 2026 sería el mes de más volumen de la palta a Europa
- **THEN** la tarjeta no muestra noviembre de 2026

#### Scenario: Fruta en consignación
- **WHEN** el limón vendió a firme menos de 20% de su volumen en los últimos 36 meses
- **THEN** la tarjeta del limón dice «Valor central declarado · rango según valor final» y no «FOB declarado provisorio»

#### Scenario: Cómo se obtiene el precio
- **WHEN** se abre la portada
- **THEN** la tarjeta de la mandarina dice «FOB ajustado · valor final ODEPA»

### Requirement: Aviso de datos desactualizados
La app SHALL mostrar el aviso «Datos desactualizados» bajo la barra superior cuando el último mes con datos sea anterior a hoy menos 4 meses.

#### Scenario: Actualización detenida
- **WHEN** hoy es diciembre de 2026 y el último dato es de julio de 2026
- **THEN** se muestra el aviso con el último mes publicado

### Requirement: Contacto configurable
Los botones de contacto y la sección final de la portada SHALL usar la URL de `MARCA$contacto`, y MUST NOT mostrarse mientras esa URL no esté definida.

#### Scenario: Sin URL de contacto
- **WHEN** `MARCA$contacto` es `NA`
- **THEN** la portada no muestra botones de contacto ni la sección final de llamado a la acción

### Requirement: Precio por caja en Inicio
Cada tarjeta de fruta de Inicio con estimación SHALL mostrar, bajo el precio por kilo, el valor central × kilos de la caja típica de la especie (`CAJA_KG`). Las tarjetas fuera de temporada MUST NOT mostrarlo.

#### Scenario: Tarjeta de cereza
- **WHEN** la tarjeta de cereza a China tiene un valor central de US$ 4,50/kg
- **THEN** muestra también «≈ US$ 22,50 por caja de 5 kg»

#### Scenario: Fuera de temporada
- **WHEN** una tarjeta está fuera de temporada
- **THEN** no muestra precio por caja

### Requirement: Lectura en celulares
En una pantalla de 390 px de ancho, la página MUST NOT ser más ancha que la pantalla. Las tablas que no quepan SHALL desplazarse dentro de su panel.

#### Scenario: Celular
- **WHEN** el usuario abre la app en un celular de 390 px de ancho
- **THEN** la barra con la marca y el botón del menú cabe en la pantalla y la página no se desplaza hacia el lado

### Requirement: Texto de la marca de demostración
La portada MUST NOT hablar de «nuestros productores» ni de otros vínculos que la marca de demostración no tiene.

#### Scenario: Portada
- **WHEN** el usuario abre Inicio
- **THEN** la sección de servicios se titula «Para productores y exportadores»
