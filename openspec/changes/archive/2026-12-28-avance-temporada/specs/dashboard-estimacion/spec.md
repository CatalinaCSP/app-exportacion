## ADDED Requirements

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
