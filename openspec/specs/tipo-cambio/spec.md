# tipo-cambio Specification

## Purpose
Mantener la serie del dólar observado (CLP por US$) diaria y su promedio mensual, que el modelo usa como variable explicativa.

## Requirements

### Requirement: Fuente principal y respaldo
El sistema SHALL obtener el dólar observado (serie F073.TCO.PRE.Z.D) desde la API del Banco Central cuando existan `BCCH_USER` y `BCCH_PASS`, y desde mindicador.cl en caso contrario o si la API falla. La respuesta de la API MUST leerse correctamente tanto si viene en UTF-8 como en Latin-1.

#### Scenario: Sin credenciales
- **WHEN** `BCCH_USER` o `BCCH_PASS` están vacías
- **THEN** se usa mindicador.cl y se informa la fuente usada

#### Scenario: Respuesta del Banco Central en Latin-1
- **WHEN** hay credenciales válidas y la API responde con texto en Latin-1 (por ejemplo, "Dólar")
- **THEN** la respuesta se parsea sin error y se informa "API Banco Central" como fuente

### Requirement: Descarga incremental
El sistema SHALL pedir datos solo desde el inicio del año del último dato guardado, salvo que se solicite la serie completa, y los datos nuevos MUST reemplazar a los guardados en las mismas fechas.

#### Scenario: Actualización normal
- **WHEN** el último dato guardado es de marzo de 2026
- **THEN** se descarga desde el 1 de enero de 2026 en adelante

### Requirement: Resiliencia ante fallas
El sistema MUST conservar los datos guardados y continuar la actualización si la fuente no responde, avisando hasta qué fecha llegan; solo SHALL fallar si no hay datos guardados.

#### Scenario: Fuente caída con datos previos
- **WHEN** ambas fuentes fallan y existe la serie guardada
- **THEN** se mantiene la serie, se avisa la fecha del último dato y el flujo sigue

#### Scenario: Fuente caída sin datos previos
- **WHEN** ambas fuentes fallan y no hay serie guardada
- **THEN** el proceso se detiene con un mensaje de error

### Requirement: Promedio mensual
El sistema SHALL guardar el promedio mensual del dólar observado junto con la fuente de cada mes.

#### Scenario: Mes con datos diarios
- **WHEN** hay 21 días hábiles con dólar en un mes
- **THEN** se guarda su promedio como dólar de ese mes
