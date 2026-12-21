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
La app SHALL mostrar en el pie de página las fuentes, el último mes con datos y la fecha de entrenamiento del modelo, y en "Acerca de" qué se estima, las fuentes y las precauciones de interpretación (consignación, promedio por especie, el rango no anticipa shocks nuevos).

#### Scenario: Pie de página
- **WHEN** el último dato es de octubre de 2026
- **THEN** el pie indica las fuentes, "Datos hasta" ese mes y la fecha de entrenamiento

### Requirement: Portada honesta
La portada SHALL presentar el dashboard como precio de referencia con rangos, y sus cifras de desempeño MUST salir de la validación realista (error típico hacia adelante y cobertura del rango fuera de muestra), no de la validación de 1 mes con volumen real.

#### Scenario: Cifras de la portada
- **WHEN** se re-entrena el modelo
- **THEN** las cifras de la portada se actualizan con la nueva validación realista

### Requirement: Identidad de marca
La app SHALL presentarse con la marca de la exportadora definida en `MARCA` (nombre, subtítulo y logo en la barra superior y en el título de la pestaña), con la paleta verde, naranja y crema de la interfaz. Inference MUST aparecer solo como crédito en el pie («Hecho por» con su logo), no como marca principal.

#### Scenario: Barra superior y pie
- **WHEN** se abre el dashboard
- **THEN** la barra superior muestra el logo y el nombre de `MARCA$nombre` (hoy «Huerto Frutal»), y el pie muestra «Huerto Frutal · Exportadora de fruta fresca» y «Hecho por Inference» con el logo de Inference

### Requirement: Panorama de la portada
La portada SHALL mostrar una tarjeta por fruta con el precio de referencia de su mercado principal para el primer mes de temporada sin datos observados, indicando ese mes como «mes AAAA · estimado», con su rango P10–P90 y la comparación con el mismo mes del año anterior.

#### Scenario: Fruta con temporada lejana
- **WHEN** el último dato publicado es de octubre de 2026 y el kiwi a Europa está fuera de temporada hasta marzo
- **THEN** la tarjeta del kiwi dice «mar 2027 · estimado» y compara con marzo de 2026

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
