## MODIFIED Requirements

### Requirement: Navegación
La app SHALL tener las pestañas Inicio, Estimación, Histórico, Modelo y Acerca de.

#### Scenario: Pestañas disponibles
- **WHEN** hay dataset y modelo
- **THEN** se muestran las pestañas Inicio, Estimación, Histórico, Modelo y Acerca de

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

## ADDED Requirements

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
