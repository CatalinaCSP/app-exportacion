# precio-variedad Specification

## Purpose

Guardar, desde el Boletín de fruta de ODEPA, el precio y el volumen de exportación por variedad (según el código arancelario), mercado y mes, para mostrar la referencia de cada variedad sin depender de los DUS de Aduanas.

## Requirements

### Requirement: Variedades por código arancelario
El sistema SHALL asignar cada código arancelario de las especies a una variedad según una tabla de configuración. En manzana, pera y uva, la variedad es la del código. Durazno y nectarín, y mandarina y clementina, van por separado, también con los códigos anteriores a 2017. En arándano y kiwi, la variedad es «Orgánico» o «Convencional». Cereza, ciruela, limón y palta MUST NOT tener apertura.

#### Scenario: Manzana orgánica
- **WHEN** llega el código 0808.10.21 (Royal Gala orgánica)
- **THEN** se asigna a la variedad «Royal Gala» de manzana

#### Scenario: Mandarina antes de 2017
- **WHEN** llega el código 0805.20.20 (clementinas, hasta 2016)
- **THEN** se asigna a «Clementina», igual que 0805.22.00 desde 2017

#### Scenario: Arándano
- **WHEN** llegan los códigos 0810.40.21 y 0810.40.29
- **THEN** quedan como «Orgánico» y «Convencional»

### Requirement: Variedades menores
El código que el arancel llama «las demás variedades» y las variedades con menos de 1% del volumen de su especie en el período del boletín SHALL agruparse en una sola variedad, «Otras variedades». En uva, la nota del panel SHALL decir que ahí van las variedades nuevas, que el código no distingue.

#### Scenario: Pera D'Anjou
- **WHEN** la pera D'Anjou suma menos de 1% de las toneladas de pera
- **THEN** sus toneladas y su FOB se suman a «Otras variedades», junto con el código «las demás variedades de peras»

### Requirement: Serie guardada por variedad
Al descargar el boletín, el sistema SHALL guardar en `data/raw/odepa_historico/variedades_odepa.csv` los kilos y el FOB por especie, variedad, país y mes de todas sus hojas (el país se agrupa en mercados al leerlo, como en Aduanas). SHALL reescribirlo solo si su contenido cambia. Esa serie MUST NOT decidir si se re-entrena el modelo.

#### Scenario: Boletín sin cambios
- **WHEN** el boletín nuevo trae las mismas cifras que la serie guardada
- **THEN** el archivo no se reescribe

#### Scenario: Solo cambian las variedades
- **WHEN** la serie por variedad cambia pero la serie por especie no tiene revisiones relevantes
- **THEN** se guarda la serie por variedad y la actualización no re-entrena el modelo

### Requirement: Meses provisorios
Los últimos `AJUSTE$meses_provisorio` meses del boletín SHALL marcarse como provisorios, porque aún no tienen los Informes de Variación de Valor. El resto SHALL marcarse como valor final.

#### Scenario: Boletín hasta noviembre
- **WHEN** el boletín trae datos hasta nov-2026 y `meses_provisorio` es 6
- **THEN** jun-2026 a nov-2026 quedan como provisorios y may-2026 como valor final

### Requirement: ODEPA no disponible
Si ODEPA no responde o el Excel cambia de formato, el sistema MUST conservar la serie por variedad guardada y seguir con la actualización.

#### Scenario: Boletín caído
- **WHEN** la página del boletín no responde
- **THEN** `variedades_odepa.csv` queda como estaba y el registro dice «ODEPA no disponible»
