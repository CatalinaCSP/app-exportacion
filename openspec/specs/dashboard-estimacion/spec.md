# dashboard-estimacion Specification

## Purpose
Pestaña principal del dashboard: permite elegir especie, mercado y mes, ajustar el volumen supuesto y ver el precio estimado, su rango y el pronóstico de la temporada.

## Requirements

### Requirement: Selección del escenario
La pestaña SHALL ofrecer las especies ordenadas por volumen exportado, los mercados de esa especie con envíos en los últimos 36 meses ordenados por volumen, y los 15 meses siguientes al último dato. SHALL marcar los meses fuera de temporada, los de envíos marginales y los que ya pasaron sin datos publicados, e indicar hasta qué mes hay datos. SHALL preseleccionar el mismo mes que la tarjeta de la portada (el mes peak), o el primero en temporada si no lo hay.

#### Scenario: Cambio de especie
- **WHEN** el usuario elige otra especie
- **THEN** la lista de mercados se actualiza, se selecciona el de mayor volumen y el mes preseleccionado es el de la tarjeta de esa fruta en la portada

#### Scenario: Mes pasado sin datos publicados
- **WHEN** hoy es diciembre de 2026 y el último dato es de octubre de 2026
- **THEN** noviembre de 2026 aparece como "nov 2026 (ya pasó, sin datos publicados)" y la nota indica "Datos de Aduanas hasta oct 2026"

### Requirement: Resultado del escenario
La pestaña SHALL mostrar el precio FOB estimado (valor central), el rango probable y la variación frente al mismo mes del año anterior, o "sin dato" si ese mes no hubo envíos, junto con una tabla de los datos usados en la estimación. Si el rango es muy incierto, la tarjeta del rango SHALL decir «Muy incierto» en vez de los números. La UI MUST NOT usar los términos «P10–P90» ni «mediana».

#### Scenario: Aviso fuera de temporada
- **WHEN** el mes elegido está fuera de temporada o es de envíos marginales
- **THEN** se muestra un aviso de que ese mes no tiene estimación, sin precio ni rango

#### Scenario: Rango muy incierto
- **WHEN** el P90 del mes elegido supera `VISIBLE$ratio_max` veces su P10, o su P10 es menor que `VISIBLE$p10_min` veces el valor central
- **THEN** la tarjeta del rango dice «Muy incierto», y el gráfico no muestra la barra del rango de ese mes ni sus números

#### Scenario: Especie en consignación
- **WHEN** la especie elegida vendió a firme menos de `CONSIGNACION$umbral_firme` de su volumen de los últimos `CONSIGNACION$meses` (por ejemplo, mandarina)
- **THEN** el aviso dice de qué precio aprende la estimación (en la mandarina, el ajustado con el valor final de ODEPA) y no dice que la especie no tiene serie

#### Scenario: Especie que aprende de lo declarado
- **WHEN** la especie elegida no está en `AJUSTE$entrena_ajustado` (por ejemplo, cereza o limón)
- **THEN** se muestra un aviso de que el valor central sigue el FOB declarado y el rango está calibrado contra el valor final que registra ODEPA

### Requirement: Gráfico de serie y pronóstico
La pestaña SHALL graficar el precio observado de los últimos 48 meses, el pronóstico de temporada (mediana y banda P10–P90) sin los meses de envíos marginales, y el mes seleccionado con su rango, cortando las líneas en los meses sin envíos.

#### Scenario: Cambio de supuesto
- **WHEN** el usuario cambia solo el mes (único supuesto que elige)
- **THEN** se actualiza la marca del mes seleccionado sin redibujar la serie ni el pronóstico

#### Scenario: Cambio de especie o mercado
- **WHEN** el usuario elige otra especie o mercado
- **THEN** el gráfico existente actualiza datos y color sin recrearse y sin recalcular el pronóstico

#### Scenario: Volumen del mes
- **WHEN** se grafica un mes observado o pronosticado
- **THEN** el tamaño del punto es proporcional (en una misma escala) a la raíz del volumen del mes, y al pasar el mouse se ven las toneladas y el % a firme (o las toneladas supuestas en el pronóstico)

#### Scenario: Formato chileno
- **WHEN** el usuario pasa el mouse por un punto o lee los ejes del gráfico
- **THEN** los precios se muestran con coma decimal y punto de miles (p. ej. «US$ 1,17/kg»), los meses en español, y la marca del mes seleccionado indica su rango P10–P90 o «muy incierto»

### Requirement: Escenario coherente con el pronóstico
El escenario de un mes futuro SHALL estimarse con la historia observada más los meses ya pronosticados antes de él, de modo que coincida con el pronóstico de temporada de ese mes.

#### Scenario: Mes en temporada con volumen por defecto
- **WHEN** el usuario elige enero 2027 para cereza a China
- **THEN** la mediana y el rango de la estimación son iguales a los del pronóstico de enero 2027

### Requirement: Origen del precio de referencia
La tabla de datos de la estimación SHALL indicar el mes del último precio de referencia, si ese mes es pronosticado, y explicar que se ignoran los envíos marginales.

#### Scenario: Referencia pronosticada
- **WHEN** el mes elegido es posterior al primer mes pronosticado
- **THEN** el último precio de referencia muestra el mes anterior con la marca "pronosticado"

### Requirement: Confiabilidad de la estimación
La pestaña SHALL mostrar el error típico de la especie-mercado en la validación realista y SHALL avisar cuando ese error supera en 30% al error general, o cuando el mes elegido está a más de un mes de hoy.

#### Scenario: Mercado volátil
- **WHEN** el usuario elige cereza a China
- **THEN** ve el error típico en la tabla de datos y un aviso de que la estimación es menos confiable

### Requirement: Volumen típico como dato
La pestaña MUST NOT pedir el volumen al usuario. SHALL estimar con el volumen típico del mes y mostrarlo en la tabla de datos como «Volumen típico del mes (t, mediana de 3 años)». Tampoco se pide el dólar.

#### Scenario: Sin campo de volumen
- **WHEN** el usuario elige una especie, un mercado y un mes
- **THEN** la estimación usa el volumen típico de ese mes y no hay ningún campo para editar el volumen

### Requirement: Texto del rango según la validación
La tarjeta del rango probable SHALL explicar su confiabilidad con datos de la validación realista. Si el error de la especie-mercado es alto, SHALL decir que el rango es más incierto; si no, SHALL decir cuántos de cada 10 precios publicados cayeron en el rango.

#### Scenario: Mercado estable
- **WHEN** el error típico de la especie-mercado no supera en 30% al error general
- **THEN** la tarjeta dice «En las pruebas, N de cada 10 precios publicados cayeron en el rango»

### Requirement: Meses sin estimación
La pestaña MUST NOT mostrar precio, rango ni tabla de datos para un mes fuera de temporada ni para un mes de envíos marginales, es decir, uno cuyo volumen típico no llega a `VISIBLE$frac_peak` del volumen del mes de más volumen de esa especie-mercado. En su lugar SHALL mostrar un aviso que diga «sin estimación» y pida elegir otro mes. El modelo SHALL seguir pronosticando esos meses para encadenar los siguientes.

#### Scenario: Envíos marginales
- **WHEN** el usuario elige noviembre de 2026 para cereza a China (cerca de 3% del volumen de enero)
- **THEN** ve el aviso «Envíos marginales … sin estimación» y no ve precio ni rango

#### Scenario: Fuera de temporada
- **WHEN** el usuario elige julio de 2027 para cereza a China
- **THEN** ve un aviso de que el mes no es parte de la temporada, sin estimación

### Requirement: Referencia por variedad
Cuando el mes elegido tiene estimación y la especie tiene apertura por variedad, la pestaña SHALL mostrar debajo de las tarjetas una tabla «Referencia por variedad». Lleva una fila por variedad con premio en ese mercado y mes, con el premio en porcentaje y el precio de referencia, que es el valor central de la especie × el premio. Cuando el premio viene de todos los mercados, SHALL marcarse con un asterisco que la nota explica.

#### Scenario: Manzana a Estados Unidos
- **WHEN** el usuario elige manzana, Estados Unidos y un mes con estimación de US$ 1,20/kg, y la Granny Smith tiene premio 1,15 en ese mercado y mes
- **THEN** la tabla muestra «Granny Smith · +15% · US$ 1,38/kg» junto a las demás variedades

#### Scenario: Variedad sin premio
- **WHEN** una variedad con envíos al mercado no tiene premio en ese mes
- **THEN** no aparece en la tabla

#### Scenario: Premio de todos los mercados
- **WHEN** la Fuji no tiene historia en el mercado y su premio sale de todos los mercados
- **THEN** su premio lleva un asterisco y la nota dice que con asterisco el premio es de todos los mercados

### Requirement: Orden de la referencia por variedad
Las filas de la tabla «Referencia por variedad» SHALL ir de mayor a menor volumen de la variedad en ese mercado en los últimos 36 meses, con «Otras variedades» al final.

#### Scenario: Otras variedades al final
- **WHEN** en uva a Estados Unidos «Otras variedades» es la de más volumen
- **THEN** igual aparece en la última fila

### Requirement: Alcance de la referencia por variedad
La tabla SHALL decir que es una referencia, no una estimación validada por variedad: muestra cuánto más o menos se pagó la variedad frente a la especie en el mismo mes de los 3 años previos, y el rango probable es el de la especie. En uva SHALL decir que «Otras variedades» incluye las variedades nuevas. En cereza, ciruela, limón y palta, sin serie por variedad o en meses sin estimación, la tabla MUST NOT aparecer.

#### Scenario: Cereza
- **WHEN** el usuario elige cereza
- **THEN** no aparece la tabla de referencia por variedad

#### Scenario: Mes sin estimación
- **WHEN** el mes elegido está fuera de temporada o es de envíos marginales
- **THEN** no aparece la tabla

#### Scenario: Uva
- **WHEN** el usuario elige uva
- **THEN** la nota de la tabla dice que «Otras variedades» incluye las variedades nuevas, que el código arancelario no distingue

### Requirement: Precio por caja
La pestaña Estimación SHALL tener un campo «Kilos por caja» que toma el formato típico de la especie (`CAJA_KG`) cada vez que se elige una especie y que el usuario puede cambiar. Cuando el mes tiene estimación, la tarjeta del precio estimado SHALL mostrar además el valor central × kilos por caja, y la tarjeta del rango el rango × kilos por caja, salvo que el rango sea «Muy incierto».

#### Scenario: Cereza con la caja típica
- **WHEN** el usuario elige cereza (caja típica de 5 kg) y un mes con valor central de US$ 4,50/kg y rango US$ 3,30–8,00/kg
- **THEN** la tarjeta del precio muestra «US$ 22,50 por caja de 5 kg» y la del rango «US$ 16,50–40,00 por caja»

#### Scenario: Otro peso de caja
- **WHEN** el usuario cambia los kilos por caja a 2,5
- **THEN** la tarjeta del precio muestra «US$ 11,25 por caja de 2,5 kg»

### Requirement: Alcance del precio por caja
La pestaña SHALL decir que el peso es un formato de referencia y que el precio que se estima es por kilo neto. Si el campo «Kilos por caja» queda vacío o no es mayor que cero, MUST NOT mostrarse el equivalente por caja.

#### Scenario: Campo vacío
- **WHEN** el usuario borra los kilos por caja
- **THEN** las tarjetas muestran solo el precio por kilo

### Requirement: Lo que estimamos vs lo que pasó
La pestaña Estimación SHALL mostrar, para la especie-mercado elegida, un panel «Lo que estimamos vs lo que pasó» con las estimaciones del historial de los últimos 36 meses: rango, valor central y valor final, con los meses en que el valor final cayó fuera del rango marcados de otra forma. El panel SHALL decir cuántas de esas estimaciones tuvieron el valor final dentro del rango y el error típico del valor central.

#### Scenario: Cereza a China
- **WHEN** el usuario elige cereza a China
- **THEN** ve las estimaciones de las últimas temporadas junto al valor final, con enero y febrero de 2026 marcados fuera del rango

### Requirement: Alcance del historial en la pestaña
El panel SHALL decir que son estimaciones de las pruebas (el modelo reentrenado con los datos de cada fecha), no estimaciones publicadas. Con menos de 4 estimaciones SHALL decir que son pocas para juzgar; sin historial para la especie-mercado o sin historial en el modelo, el panel MUST NOT aparecer.

#### Scenario: Pocas estimaciones
- **WHEN** la especie-mercado tiene 2 estimaciones en los últimos 36 meses
- **THEN** el panel lo dice junto al gráfico

#### Scenario: Modelo sin historial
- **WHEN** el modelo guardado no trae historial
- **THEN** no aparece el panel

### Requirement: Sesgo del valor central
Cuando la especie elegida tiene sesgo según el historial de estimaciones (al menos 2 de cada 3 estimaciones del mismo lado del valor final y mediana a 5% o más), el aviso de confiabilidad de la pestaña Estimación SHALL decir de qué lado suele quedar el valor central, cuántas de cada 10 estimaciones quedaron de ese lado y la mediana de la diferencia. En especies sin sesgo o sin historial MUST NOT aparecer esa frase.

#### Scenario: Uva de mesa
- **WHEN** el usuario elige uva de mesa, que en las pruebas quedó bajo el valor final en 69% de las estimaciones con mediana −11%
- **THEN** el aviso dice que el valor central suele quedar bajo el valor final: 7 de cada 10 veces, en mediana 11%

#### Scenario: Manzana
- **WHEN** el usuario elige manzana, sin sesgo claro
- **THEN** el aviso no menciona sesgo

### Requirement: Avisos breves
Cada aviso de confiabilidad de la pestaña Estimación (ajuste con ODEPA, sesgo, mercado incierto, plazo) SHALL ir en su propia línea y decir una sola idea, sin repetir la especie ni el mercado que ya están en el selector.

#### Scenario: Uva de mesa a Estados Unidos en marzo de 2027
- **WHEN** el usuario elige uva de mesa a Estados Unidos, un mercado con error alto, para un mes a más de uno de hoy
- **THEN** ve cuatro líneas cortas: el ajuste, el sesgo bajo el valor final, el mercado más incierto con su error típico y el aviso de plazo

### Requirement: Calculadora de retorno
La pestaña Estimación SHALL ofrecer una sección plegable «Calcula tu retorno (opcional)», cerrada por defecto, que usa el FOB ingresado o, si está vacío, el valor central estimado. SHALL calcular el retorno por caja = FOB por caja × (1 − comisión) − costos por caja; por kilo exportado = retorno por caja / kilos por caja; y, con el % exportable, por kilo entregado = retorno por kilo exportado × % exportable. Muestra US$ y pesos (último dólar observado).

#### Scenario: Cereza con su liquidación
- **WHEN** el FOB es US$ 4,50/kg, la caja de 5 kg, la comisión 8%, materiales US$ 2,00, packing y frío US$ 1,50 y flete US$ 0,50 por caja, y la fruta exportable 80%
- **THEN** el retorno es US$ 16,70 por caja, US$ 3,34 por kilo exportado y US$ 2,67 por kilo entregado

#### Scenario: FOB vacío
- **WHEN** el usuario no escribe un FOB
- **THEN** la calculadora usa el valor central estimado del mes elegido y lo dice

### Requirement: Alcance de la calculadora de retorno
Las casillas de costos MUST venir vacías, sin valores supuestos. Sin comisión ni costos ingresados, la sección MUST NOT mostrar un retorno y SHALL pedir los números de la liquidación o del contrato. Sin % exportable, MUST NOT mostrar el retorno por kilo entregado. La sección SHALL decir que el FOB de la app es un promedio de todos los calibres y que el resultado no reemplaza la liquidación.

#### Scenario: Sin costos
- **WHEN** el usuario abre la sección y no ingresa costos
- **THEN** no ve un retorno, sino una indicación de ingresar los costos de su liquidación

#### Scenario: Sin % exportable
- **WHEN** el usuario ingresa costos pero no el % exportable
- **THEN** ve el retorno por caja y por kilo exportado, sin el retorno por kilo entregado

### Requirement: Avance de la temporada
La pestaña Estimación SHALL mostrar, para la especie elegida, las toneladas exportadas en la temporada en curso (desde el mes de `INICIO_TEMPORADA` hasta el último mes con datos) y en los mismos meses de la temporada anterior, por mercado: los 6 de mayor volumen, el mercado elegido si no está entre ellos, «Otros mercados» y «Total», con la variación.

#### Scenario: Cereza en noviembre
- **WHEN** el último dato es de noviembre de 2026 y la especie es cereza
- **THEN** el panel se titula «Avance de la temporada 2026-27», suma septiembre a noviembre de 2026 y lo compara con septiembre a noviembre de 2025

#### Scenario: Temporada sin envíos
- **WHEN** la especie no registra envíos en la temporada en curso (por ejemplo, uva en noviembre)
- **THEN** el panel dice que la temporada todavía no registra envíos, sin tabla

### Requirement: Cortes del avance de la temporada
Los envíos de los meses previos al inicio de la temporada MUST contarse en la temporada anterior. La variación de un mercado MUST NOT mostrarse si la temporada anterior llevaba menos de `AVANCE_MIN_T` toneladas a la misma fecha.

#### Scenario: Cola de la temporada anterior
- **WHEN** hubo envíos de cereza en agosto de 2026
- **THEN** no se suman a la temporada 2026-27, sino al total de la 2025-26

#### Scenario: Mercado con poco volumen el año anterior
- **WHEN** un mercado llevaba menos de `AVANCE_MIN_T` toneladas a la misma fecha de la temporada anterior
- **THEN** su variación aparece como «—»

### Requirement: Lectura del avance de la temporada
El panel SHALL resumir el total, su variación y qué parte de su total llevaba la temporada anterior a la misma fecha, y si era menos del 10% SHALL avisar que la temporada recién empieza. SHALL decir que es contexto, no una señal de precio, porque en los datos el volumen casi no anticipó el precio, e indicar los meses que vienen de ODEPA como provisorios. MUST NOT sugerir que más volumen implica menor precio.

#### Scenario: Mes de ODEPA
- **WHEN** noviembre de 2026 viene de ODEPA
- **THEN** la nota dice que los datos de nov 2026 son de ODEPA y provisorios hasta que Aduanas los publique
