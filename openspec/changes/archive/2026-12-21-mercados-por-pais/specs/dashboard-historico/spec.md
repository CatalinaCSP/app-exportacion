## MODIFIED Requirements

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
