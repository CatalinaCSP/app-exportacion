# dashboard-historico Specification

## Purpose
Pestaña para explorar precios y volúmenes históricos de una especie por mercado y período, y descargar los datos.

## Requirements

### Requirement: Filtros
La pestaña SHALL permitir elegir una especie, uno o más mercados (por defecto los tres de mayor volumen para esa especie), un rango de años (por defecto los últimos cinco) y el precio a mostrar: «Ajustado (valor final)», por defecto, o «Declarado en Aduanas», con una nota que explique cuál se ve.

#### Scenario: Mercados por defecto
- **WHEN** el usuario elige una especie
- **THEN** quedan seleccionados los tres mercados con más volumen de esa especie

#### Scenario: Precio declarado
- **WHEN** el usuario elige «Declarado en Aduanas»
- **THEN** los gráficos de precio muestran el FOB declarado en los DUS

### Requirement: Gráficos
La pestaña SHALL mostrar el precio FOB mensual por mercado, el perfil de temporada (precio promedio ponderado por mes ordenado de julio a junio, con el número de temporadas) y el volumen mensual en toneladas apilado por mercado. El color de cada mercado SHALL seguir el orden en que se eligieron los mercados, igual en los tres gráficos, para que los mercados comparados nunca compartan color; "Otros" SHALL ser siempre gris.

#### Scenario: Meses sin envíos
- **WHEN** hay meses sin envíos entre temporadas
- **THEN** las líneas de precio se cortan en vez de unir los puntos

#### Scenario: Cambio de filtros
- **WHEN** el usuario cambia especie, mercados o años
- **THEN** los tres gráficos actualizan sus datos y colores sin recrearse, y un mismo mercado tiene el mismo color en los tres

#### Scenario: Colores de la selección
- **WHEN** el usuario elige Países Bajos, Reino Unido y España
- **THEN** cada uno tiene un color distinto (el primero, el segundo y el tercero de la paleta)

#### Scenario: Toneladas en el precio
- **WHEN** el usuario pasa el mouse por un punto del precio mensual
- **THEN** ve el precio y las toneladas exportadas ese mes

#### Scenario: Formato chileno y leyenda
- **WHEN** el usuario pasa el mouse por un mes de cualquiera de los tres gráficos
- **THEN** ve en un solo recuadro el valor de cada mercado elegido, con coma decimal y punto de miles, y la leyenda muestra solo los mercados elegidos que tienen datos

### Requirement: Tabla descargable
La pestaña SHALL mostrar una tabla con mes, mercado, FOB ajustado y declarado en US$/kg, tipo de ajuste, toneladas, FOB ajustado en miles de US$ y % a firme, del más reciente al más antiguo, descargable en CSV y Excel. La descarga SHALL incluir todas las filas filtradas, no solo la página visible, en un archivo con el nombre de la especie.

#### Scenario: Exportar
- **WHEN** el usuario pulsa «Descargar CSV» o «Descargar Excel» con una tabla de varias páginas
- **THEN** descarga todas las filas filtradas, en un archivo cuyo nombre incluye la especie

### Requirement: Competencia en la Unión Europea
La pestaña Histórico SHALL mostrar, para la especie y los años elegidos, las toneladas que la UE importa por mes desde sus orígenes principales (columnas apiladas) y el precio en euros por kilo de cada origen (líneas, solo en meses con al menos 20 t), con Chile en el color de la marca. SHALL explicar que el precio es el valor de aduana en euros, comparable entre orígenes y no con el FOB chileno, y que no incluye al Reino Unido.

#### Scenario: Arándano
- **WHEN** el usuario elige arándano
- **THEN** ve las toneladas y el precio de Perú, Marruecos, Chile, Sudáfrica y el quinto origen

#### Scenario: Cereza
- **WHEN** el usuario elige cereza
- **THEN** ve una nota de que la cereza chilena casi no va a Europa y su competencia está en China

#### Scenario: Sin datos de Eurostat
- **WHEN** no existe `importaciones_ue.csv`
- **THEN** el panel dice que aún no hay datos y el resto de la pestaña funciona igual
