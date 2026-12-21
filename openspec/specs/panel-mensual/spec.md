# panel-mensual Specification

## Purpose
Unir las fuentes en un panel con una fila por especie, mercado y mes, con el precio FOB promedio que el modelo aprende y el dashboard muestra.

## Requirements

### Requirement: Agrupación en mercados
El sistema SHALL agrupar los países de destino en los mercados configurados (Estados Unidos, China, Europa, Asia (otros), Latinoamérica, Canadá, Oceanía, Medio Oriente y África) sin distinguir mayúsculas ni tildes, reconociendo las glosas truncadas de Aduanas, y asignar a "Otros" los que no calcen. "Otros" MUST quedar bajo 0,5% del volumen.

#### Scenario: Hong Kong
- **WHEN** el país de destino es HONG KONG
- **THEN** se asigna al mercado China

#### Scenario: Glosa truncada
- **WHEN** el país de destino viene como «PAISES BAJO» o «REPUBLICA CHECA»
- **THEN** se asigna al mercado Europa

#### Scenario: Oceanía
- **WHEN** el país de destino es NUEVA ZELANDIA o AUSTRALIA
- **THEN** se asigna al mercado Oceanía

#### Scenario: Revisión de "Otros"
- **WHEN** se construye el dataset
- **THEN** se informan los países con más volumen que quedaron en "Otros"

### Requirement: Precio FOB promedio ponderado
Para cada especie-mercado-mes, el sistema SHALL calcular FOB total, kilos totales, precio FOB/kg como FOB total dividido por kilos, y el porcentaje de kilos vendidos a firme. El precio SHALL guardarse declarado, final (ajustado con el Banco Central) y el que usa el modelo (ver `ajuste-bcch`).

#### Scenario: Varios países en un mercado
- **WHEN** Europa recibe 100 t a US$ 3/kg y 300 t a US$ 2/kg en un mes
- **THEN** el precio declarado del mercado ese mes es US$ 2,25/kg

#### Scenario: % a firme con varios países
- **WHEN** un mercado-mes reúne varios países con datos de Aduanas
- **THEN** el % a firme es la suma de kilos a firme dividida por los kilos con modalidad conocida, entre 0 y 1, nunca vacío

### Requirement: Volumen mínimo
El sistema MUST excluir las especie-mercado-mes con menos kilos que el mínimo configurado (por defecto 20.000 kg).

#### Scenario: Envío marginal
- **WHEN** una especie-mercado-mes suma 5.000 kg
- **THEN** no aparece en el panel

### Requirement: Dólar del mes
El sistema SHALL agregar el dólar observado promedio de cada mes, y dejarlo vacío cuando no haya serie de tipo de cambio.

#### Scenario: Sin serie de dólar
- **WHEN** no existe el archivo de tipo de cambio mensual
- **THEN** el panel se construye con el dólar vacío

### Requirement: Requiere datos de Aduanas
El sistema MUST detenerse con un mensaje que indique el script a ejecutar si no hay agregados de Aduanas.

#### Scenario: Caché vacía
- **WHEN** no hay agregados de Aduanas guardados
- **THEN** el proceso se detiene indicando ejecutar scripts/01_descargar_aduanas.R
