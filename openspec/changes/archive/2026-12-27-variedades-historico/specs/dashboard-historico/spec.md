# Spec Delta

## ADDED Requirements

### Requirement: Precio por variedad
Para las especies con apertura por variedad, la pestaña Histórico SHALL mostrar el precio FOB mensual de cada variedad (US$/kg, ponderado por kilos), sumando los mercados y años elegidos. Solo SHALL mostrar los meses con al menos 20 t de esa variedad. Los meses provisorios SHALL verse distintos de los de valor final. La nota del panel SHALL decir que la fuente es ODEPA y que el precio no cambia con el botón «Declarado en Aduanas».

#### Scenario: Pera en Estados Unidos
- **WHEN** el usuario elige pera y Estados Unidos
- **THEN** ve una línea por variedad (Packham's Triumph, Abate Fetel, Coscia…) y «Otras variedades»

#### Scenario: Meses provisorios
- **WHEN** el gráfico incluye los últimos 6 meses del boletín
- **THEN** esos puntos se ven distintos y el recuadro del mouse dice «provisorio, aún sin IVV»

#### Scenario: Declarado en Aduanas
- **WHEN** el usuario elige «Declarado en Aduanas»
- **THEN** el panel por variedad sigue mostrando el FOB de ODEPA

### Requirement: Diferencia de cada variedad con la especie
Debajo del gráfico por variedad, la pestaña SHALL mostrar una tabla con una fila por temporada (julio–junio) y variedad: las toneladas, el US$/kg y la diferencia porcentual con el US$/kg de toda la especie en esos mercados y esa temporada. SHALL ir de la temporada más reciente a la más antigua.

#### Scenario: Coscia sobre el promedio
- **WHEN** en la temporada la pera Coscia vale 1,27 US$/kg y toda la pera 1,10
- **THEN** la fila de Coscia dice «+15%»

#### Scenario: Temporada con meses provisorios
- **WHEN** la temporada incluye meses provisorios
- **THEN** la fila lo indica

### Requirement: Especies sin apertura
En cereza, ciruela, limón y palta, el panel por variedad SHALL decir, en vez del gráfico, que el código arancelario no distingue sus variedades. Si no existe la serie por variedad, SHALL decir que aún no hay datos, y el resto de la pestaña SHALL funcionar igual.

#### Scenario: Cereza
- **WHEN** el usuario elige cereza
- **THEN** el panel dice que el código arancelario no distingue variedades de cereza

#### Scenario: Sin serie guardada
- **WHEN** no existe `variedades_odepa.csv`
- **THEN** el panel dice que aún no hay datos por variedad y los demás gráficos funcionan
