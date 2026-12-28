# Spec Delta

## ADDED Requirements

### Requirement: Referencia por variedad
Cuando el mes elegido tiene estimación y la especie tiene apertura por variedad, la pestaña SHALL mostrar debajo de las tarjetas una tabla «Referencia por variedad». Lleva una fila por variedad con premio en ese mercado y mes, con el premio en porcentaje, su fuente («este mercado» o «todos los mercados») y el precio de referencia, que es el valor central de la especie × el premio.

#### Scenario: Manzana a Estados Unidos
- **WHEN** el usuario elige manzana, Estados Unidos y un mes con estimación de US$ 1,20/kg, y la Granny Smith tiene premio 1,15 en ese mercado y mes
- **THEN** la tabla muestra «Granny Smith · +15% · este mercado · US$ 1,38/kg» junto a las demás variedades

#### Scenario: Variedad sin premio
- **WHEN** una variedad con envíos al mercado no tiene premio en ese mes
- **THEN** no aparece en la tabla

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
