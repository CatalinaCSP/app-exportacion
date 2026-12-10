## REMOVED Requirements

### Requirement: Volumen editable
**Reason**: En las pruebas, cambiar el volumen supuesto mueve el precio estimado entre 0 y 3%: el campo prometía una simulación que el modelo no hace.
**Migration**: Se usa siempre el volumen típico del mes (la mediana de tres años), que aparece como dato en la tabla de la estimación.

## ADDED Requirements

### Requirement: Volumen típico como dato
La pestaña MUST NOT pedir el volumen al usuario. SHALL estimar con el volumen típico del mes y mostrarlo en la tabla de datos como «Volumen típico del mes (t, mediana de 3 años)». Tampoco se pide el dólar.

#### Scenario: Sin campo de volumen
- **WHEN** el usuario elige una especie, un mercado y un mes
- **THEN** la estimación usa el volumen típico de ese mes y no hay ningún campo para editar el volumen

### Requirement: Texto del rango según la validación
La tarjeta del rango P10–P90 SHALL explicar su confiabilidad con datos de la validación realista. Si el error de la especie-mercado es alto, SHALL decir que el rango es más incierto; si no, SHALL decir cuántos de cada 10 precios reales cayeron en el rango.

#### Scenario: Mercado estable
- **WHEN** el error típico de la especie-mercado no supera en 30% al error general
- **THEN** la tarjeta dice «En las pruebas, N de cada 10 precios reales cayeron en el rango»

## MODIFIED Requirements

### Requirement: Gráfico de serie y pronóstico
La pestaña SHALL graficar el precio observado de los últimos 48 meses, el pronóstico de temporada (mediana y banda P10–P90) y el mes seleccionado con su rango, cortando las líneas en los meses sin envíos.

#### Scenario: Cambio de supuesto
- **WHEN** el usuario cambia solo el mes (único supuesto que elige)
- **THEN** se actualiza la marca del mes seleccionado sin redibujar la serie ni el pronóstico

#### Scenario: Cambio de especie o mercado
- **WHEN** el usuario elige otra especie o mercado
- **THEN** el gráfico existente actualiza datos y color sin recrearse y sin recalcular el pronóstico

#### Scenario: Volumen del mes
- **WHEN** se grafica un mes observado o pronosticado
- **THEN** el tamaño del punto es proporcional (en una misma escala) a la raíz del volumen del mes, y al pasar el mouse se ven las toneladas y el % a firme (o las toneladas supuestas en el pronóstico)

### Requirement: Escenario coherente con el pronóstico
El escenario de un mes futuro SHALL estimarse con la historia observada más los meses ya pronosticados antes de él, de modo que coincida con el pronóstico de temporada de ese mes.

#### Scenario: Mes en temporada con volumen por defecto
- **WHEN** el usuario elige enero 2027 para cereza a China
- **THEN** la mediana y el rango de la estimación son iguales a los del pronóstico de enero 2027
