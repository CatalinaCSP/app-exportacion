# complemento-odepa Specification

## Purpose
Permitir completar con cifras de ODEPA (descargadas del Boletín de fruta o copiadas a mano) las combinaciones especie-país-mes que Aduanas aún no publica, sin duplicar datos que ya vienen de Aduanas.

## Requirements

### Requirement: Carga manual desde archivos
El sistema SHALL leer los `.csv`, `.xlsx` o `.xls` de `data/raw/odepa/`, excepto la plantilla, con las columnas especie, país, año, mes, kilos (o toneladas) y FOB en US$ (o miles de US$). El país SHALL pasarse a mayúsculas sin tildes, igual que en Aduanas.

#### Scenario: Unidades alternativas
- **WHEN** un archivo trae `toneladas` y `fob_miles_usd` en lugar de `kilos` y `fob_usd`
- **THEN** se convierten a kilos y US$

#### Scenario: Faltan columnas
- **WHEN** a un archivo le falta una columna obligatoria
- **THEN** el proceso se detiene indicando el archivo y las columnas faltantes

#### Scenario: Sin archivos
- **WHEN** la carpeta no tiene archivos aparte de la plantilla
- **THEN** el dataset se construye solo con Aduanas

#### Scenario: País con tilde
- **WHEN** un archivo trae el país «España»
- **THEN** se lee como «ESPANA», igual que la glosa de Aduanas

### Requirement: Aduanas tiene prioridad
El sistema MUST usar ODEPA solo para combinaciones especie-país-mes que no existan en Aduanas, y SHALL marcar el origen de cada fila del panel.

#### Scenario: Mes publicado en ambas fuentes
- **WHEN** Aduanas y ODEPA tienen datos de la misma especie, país y mes
- **THEN** se usa el dato de Aduanas y se ignora el de ODEPA

### Requirement: Descarga automática del Boletín de fruta
El sistema SHALL buscar el Boletín de fruta de ODEPA más reciente (del mes en curso hasta 3 meses antes), descargar su Excel «Exportaciones», leer todas sus hojas y agregarlo a especie × país × mes. Con eso SHALL:
- guardar la serie completa del valor final (ver `ajuste-valor-final`);
- guardar en `data/raw/odepa/boletin_odepa.csv` solo los meses posteriores al último mes de Aduanas. Ese archivo SHALL reescribirse solo si su contenido cambia y SHALL borrarse si no queda ningún mes posterior a Aduanas.

#### Scenario: ODEPA adelanta un mes
- **WHEN** Aduanas tiene datos hasta octubre de 2026 y el último boletín trae noviembre de 2026
- **THEN** `boletin_odepa.csv` contiene solo noviembre de 2026 y el dataset llega hasta noviembre

#### Scenario: Aduanas al día
- **WHEN** el último boletín no trae meses posteriores al último de Aduanas
- **THEN** `boletin_odepa.csv` se borra y el registro dice que no hay meses que Aduanas aún no publique

#### Scenario: Mismo boletín
- **WHEN** se corre la actualización dos veces y ni el boletín ni Aduanas cambiaron
- **THEN** ni `boletin_odepa.csv` ni la serie del valor final se reescriben, así que la huella de los datos no cambia y no se reentrena

#### Scenario: Boletín aún no publicado
- **WHEN** la página del boletín del mes en curso no existe todavía
- **THEN** se usa el boletín del mes anterior

#### Scenario: Todas las hojas
- **WHEN** el Excel trae las hojas «2015-2024» y «2025-2026»
- **THEN** la serie del valor final va de enero de 2015 al último mes del boletín

### Requirement: Fallas de ODEPA
Si ODEPA no responde o el Excel cambia de formato, el sistema MUST conservar el complemento y la serie del valor final anteriores y seguir con la actualización. El sistema MUST NOT usar la API de reportes de ODEPA, que pide un token no documentado.

#### Scenario: ODEPA no responde
- **WHEN** la página o el Excel de ODEPA no se pueden descargar
- **THEN** se muestra un mensaje, se dejan el `boletin_odepa.csv` y el `valor_final_odepa.csv` anteriores y la actualización continúa
