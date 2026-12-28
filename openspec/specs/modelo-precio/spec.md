# modelo-precio Specification

## Purpose
Estimar el precio FOB (US$/kg) de una especie-mercado-mes con mediana y rango P10–P90, medir su desempeño frente a métodos ingenuos y proyectar los próximos meses de temporada.

## Requirements

### Requirement: Estimación por cuantiles
El modelo SHALL entregar para cada escenario un rango P10–P90 y un valor central del precio FOB/kg, usando especie, mercado, mes del año, último precio observado, meses desde ese precio, precio del mismo mes del año anterior, volumen del mes y dólar observado. El valor central (P50) SHALL ser el promedio de los cuantiles 40, 50 y 60 del bosque, no la mediana sola, para que no repita un precio puntual del entrenamiento.

#### Scenario: Cuantiles ordenados
- **WHEN** se estima cualquier escenario válido
- **THEN** P10 ≤ P50 ≤ P90

#### Scenario: Sin precio del año anterior
- **WHEN** no hubo envíos el mismo mes del año anterior
- **THEN** se usa el último precio observado en su lugar

#### Scenario: Sin serie de dólar
- **WHEN** el panel no tiene dólar observado en ningún mes
- **THEN** el modelo se entrena sin esa variable

#### Scenario: Valor central que no copia el año anterior
- **WHEN** se calculan los pronósticos de temporada
- **THEN** menos de 2% tiene un valor central exactamente igual al precio del mismo mes del año anterior

### Requirement: Más peso a meses con más volumen
El entrenamiento SHALL ponderar cada observación según la raíz cuadrada de sus kilos.

#### Scenario: Mes de alto volumen
- **WHEN** un mes tiene cuatro veces los kilos de otro
- **THEN** pesa el doble en el entrenamiento

### Requirement: Validación temporal
El sistema SHALL reservar los últimos 12 meses como prueba, entrenar con los anteriores y reportar MAE, MAPE y MAPE ponderado por volumen del modelo y de dos métodos ingenuos (precio del mismo mes del año anterior y último precio), la cobertura del rango P10–P90 y el error por especie. El modelo final MUST entrenarse con todos los datos.

#### Scenario: Comparación con ingenuos
- **WHEN** termina el entrenamiento
- **THEN** quedan guardadas las métricas de los tres métodos sobre el mismo período de prueba

### Requirement: Resultado reproducible
El entrenamiento MUST usar una semilla fija, de modo que los mismos datos produzcan el mismo modelo.

#### Scenario: Re-entrenar sin cambios
- **WHEN** se entrena dos veces con el mismo dataset
- **THEN** las estimaciones son idénticas

### Requirement: Valores por defecto del escenario
Para una especie-mercado-mes futuro, el sistema SHALL proponer como volumen la mediana de los kilos de ese mes en las últimas tres temporadas (o de toda la historia si no hay), como dólar el último observado, y SHALL considerar el mes "en temporada" solo si ese mes fue relevante (al menos `frac_relevante` del mayor mes de los 12 anteriores) en al menos dos años distintos.

#### Scenario: Mes fuera de temporada
- **WHEN** la especie se exportó a ese mercado en ese mes con volumen relevante solo un año
- **THEN** el mes se marca fuera de temporada

#### Scenario: Envíos marginales recurrentes
- **WHEN** la especie se exportó a ese mercado en ese mes varios años, pero siempre con menos de `frac_relevante` del mayor mes de los 12 anteriores
- **THEN** el mes se marca fuera de temporada y no se pronostica

### Requirement: Pronóstico de temporada
El sistema SHALL pronosticar hasta 15 meses después del último dato, solo los meses en temporada, usando cada mediana estimada como último precio del mes siguiente.

#### Scenario: Sin historia
- **WHEN** la especie nunca se exportó a ese mercado
- **THEN** no hay pronóstico

### Requirement: Pronósticos precalculados
El sistema SHALL calcular el pronóstico de temporada de todas las combinaciones especie-mercado de una vez y guardarlo junto al modelo, con los mismos valores que el cálculo por combinación.

#### Scenario: Actualización completa
- **WHEN** se ejecuta el entrenamiento del modelo
- **THEN** se guardan también los pronósticos de todas las combinaciones

#### Scenario: Pronósticos desactualizados
- **WHEN** la app inicia y los pronósticos guardados no existen o son más antiguos que el dataset o el modelo
- **THEN** se recalculan una vez, se guardan y se usan los nuevos

#### Scenario: Mismos valores
- **WHEN** se compara el pronóstico precalculado de una combinación con el calculado solo para ella
- **THEN** los cuantiles P10, P50 y P90 son iguales

### Requirement: Precio de referencia desde meses relevantes
El "último precio" y el "precio de hace 12 meses" que usa el modelo, al entrenar y al estimar, SHALL salir solo de meses relevantes: con al menos 1% del volumen del mayor mes de la misma especie-mercado en los 12 meses anteriores, incluido el propio.

#### Scenario: Envío marginal fuera de temporada
- **WHEN** el último mes con envíos de cereza a China es abril 2026 con 94 t y en los 12 meses anteriores hubo un mes de 250.000 t
- **THEN** el último precio de referencia es el del último mes relevante (febrero 2026), no el de abril

#### Scenario: Sin mes relevante para el año anterior
- **WHEN** el mismo mes del año anterior no fue relevante o no tuvo envíos
- **THEN** el precio de hace 12 meses toma el valor del último precio de referencia

### Requirement: Validación realista
El sistema SHALL validar el modelo simulando el uso del dashboard:
- desde orígenes cada 2 meses desde julio de 2017, entrenar solo con los datos disponibles a esa fecha;
- pronosticar 12 meses con volumen supuesto y pronóstico recursivo;
- comparar con el valor final por mercado (`fob_kg_final`), con el valor final del mismo mes del año anterior y con el último conocido.

En cada origen, los últimos `AJUSTE$meses_provisorio` meses MUST usar el factor típico conocido en ese momento, no el factor real. Ese factor típico es la mediana del mismo mes del año en ese especie-mercado o, si no hay, la nacional, calculada solo con factores ya definitivos en el origen. Los resultados MUST guardarse con el modelo, expresados por plazo desde hoy (considerando el atraso de Aduanas).

#### Scenario: Cifras por plazo
- **WHEN** termina el entrenamiento
- **THEN** el modelo guarda el error por plazo de los tres métodos contra el valor final, el error típico por especie-mercado y la cobertura del rango fuera de muestra

#### Scenario: Sin información futura
- **WHEN** se valida desde febrero de 2025
- **THEN** el factor de la cereza a China en febrero de 2025 es el típico de febrero y no el real, y los factores de los meses con más de `AJUSTE$meses_provisorio` meses en el origen son los reales

### Requirement: Rangos calibrados
El sistema SHALL ensanchar cada lado del rango P10–P90 con su propio factor, calculado a partir de la validación realista para que ~10% de los valores finales quede bajo P10 y ~10% sobre P90, por especie-mercado, especie o global según los datos disponibles. Cada lado SHALL partir de un ancho mínimo de 20% de la mediana. Los factores MUST ser al menos 1 y MUST NOT cambiar la mediana.

#### Scenario: Combinación volátil
- **WHEN** se estima cereza a China
- **THEN** el rango es más ancho que el del modelo sin calibrar y la mediana es la misma

#### Scenario: Rango del modelo casi nulo hacia un lado
- **WHEN** el P10 del modelo sin calibrar es casi igual a la mediana
- **THEN** ese lado se ensancha a partir del 20% de la mediana y el otro lado no se deforma

#### Scenario: Rango angosto en el mes peak
- **WHEN** el modelo sin calibrar da para la cereza a China en enero un lado alto de 14% de la mediana
- **THEN** ese lado se calibra a partir del 20% de la mediana, y el factor que resulta no deforma los meses de la misma especie-mercado que ya parten anchos

### Requirement: Mezcla con el precio del año anterior
Para los meses que están a `MEZCLA$desde_meses` o más meses del último dato publicado, y que tienen precio observado relevante del mismo mes del año anterior, la estimación SHALL ser el promedio ponderado (`MEZCLA$peso_anio_anterior`) entre la mediana del modelo y ese precio. P10 y P90 SHALL desplazarse en la misma cantidad que la mediana. El pronóstico encadenado MUST usar la mediana del modelo sin mezclar.

#### Scenario: Mes lejano con precio del año anterior
- **WHEN** el último dato es de octubre de 2026 y se estima febrero de 2027 para una especie-mercado con precio relevante en febrero de 2026
- **THEN** la mediana es el promedio de la mediana del modelo y el precio de febrero de 2026

#### Scenario: Mes cercano
- **WHEN** se estima noviembre o diciembre de 2026 con datos hasta octubre de 2026
- **THEN** la estimación es la del modelo, sin mezcla

### Requirement: Modelo liviano y coherente con su validación
El modelo final y la validación realista SHALL usar el mismo número de árboles (`NUM_ARBOLES`, hoy 300), de modo que las cifras de error y cobertura del dashboard correspondan al modelo publicado. El modelo SHALL guardarse con compresión xz.

#### Scenario: Tamaño del archivo
- **WHEN** se entrena el modelo con los 23 mercados
- **THEN** `models/modelo.rds` pesa cerca de 14 MB (antes 51 MB, con 500 árboles y gzip) y se carga en alrededor de un segundo

### Requirement: Historial de estimaciones
El resumen de la validación realista SHALL incluir, por especie-mercado-mes, la estimación del plazo «mes actual y siguiente» (valor central, rango y valor final). El rango de cada estimación SHALL calibrarse solo con los resultados de meses anteriores a su origen, y MUST NOT incluir orígenes con menos de 12 orígenes previos con resultados conocidos.

#### Scenario: Calibración sin mirar el futuro
- **WHEN** se calcula el rango de una estimación hecha en septiembre de 2024
- **THEN** los factores de calibración salen solo de estimaciones de meses anteriores a septiembre de 2024

#### Scenario: Una estimación por mes
- **WHEN** se arma el historial
- **THEN** cada especie-mercado-mes aparece una sola vez
