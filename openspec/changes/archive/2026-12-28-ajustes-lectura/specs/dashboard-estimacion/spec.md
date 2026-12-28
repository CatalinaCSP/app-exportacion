## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: Avisos breves
Cada aviso de confiabilidad de la pestaña Estimación (ajuste con ODEPA, sesgo, mercado incierto, plazo) SHALL ir en su propia línea y decir una sola idea, sin repetir la especie ni el mercado que ya están en el selector.

#### Scenario: Uva de mesa a Estados Unidos en marzo de 2027
- **WHEN** el usuario elige uva de mesa a Estados Unidos, un mercado con error alto, para un mes a más de uno de hoy
- **THEN** ve cuatro líneas cortas: el ajuste, el sesgo bajo el valor final, el mercado más incierto con su error típico y el aviso de plazo
