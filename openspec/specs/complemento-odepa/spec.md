# complemento-odepa Specification

## Purpose
Permitir completar con cifras de ODEPA, copiadas a mano, las combinaciones especie-país-mes que Aduanas aún no publica, sin duplicar datos que ya vienen de Aduanas.

## Requirements

### Requirement: Carga manual desde archivos
El sistema SHALL leer los `.csv`, `.xlsx` o `.xls` de `data/raw/odepa/`, excepto la plantilla, con las columnas especie, país, año, mes, kilos (o toneladas) y FOB en US$ (o miles de US$).

#### Scenario: Unidades alternativas
- **WHEN** un archivo trae `toneladas` y `fob_miles_usd` en lugar de `kilos` y `fob_usd`
- **THEN** se convierten a kilos y US$

#### Scenario: Faltan columnas
- **WHEN** a un archivo le falta una columna obligatoria
- **THEN** el proceso se detiene indicando el archivo y las columnas faltantes

#### Scenario: Sin archivos
- **WHEN** la carpeta no tiene archivos aparte de la plantilla
- **THEN** el dataset se construye solo con Aduanas

### Requirement: Aduanas tiene prioridad
El sistema MUST usar ODEPA solo para combinaciones especie-país-mes que no existan en Aduanas, y SHALL marcar el origen de cada fila del panel.

#### Scenario: Mes publicado en ambas fuentes
- **WHEN** Aduanas y ODEPA tienen datos de la misma especie, país y mes
- **THEN** se usa el dato de Aduanas y se ignora el de ODEPA
