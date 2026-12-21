# ajuste-bcch Specification

## Purpose

TBD - created by archiving change ajuste-bcch. Update Purpose after archive.

## Requirements

### Requirement: Serie del Banco Central
El sistema SHALL descargar de la API del Banco Central, con las credenciales de `.Renviron`, el valor mensual exportado (US$ millones, Balanza de pagos) de las especies con `ESPECIES$serie_bcch` (cereza, uva de mesa, arándano, manzana, pera, kiwi, ciruela y palta), siempre la serie completa, y guardarlo en `data/raw/bcch/exportaciones_fruta.csv`. Si la API falla, SHALL conservar lo guardado y seguir.

#### Scenario: Revisión mínima
- **WHEN** la serie descargada difiere de la guardada en menos de `AJUSTE_BCCH$tolerancia_revision` en todos los meses de al menos `valor_min_musd`, y no trae meses nuevos
- **THEN** no se reescribe el archivo guardado

#### Scenario: API caída
- **WHEN** la API del Banco Central no responde y hay datos guardados
- **THEN** se avisa hasta qué mes llegan los guardados y la actualización continúa

### Requirement: Factor de ajuste
Para cada especie-mes, el sistema SHALL calcular el factor = valor del Banco Central / FOB declarado en los DUS de todos los países, igual para todos sus mercados. En meses con FOB declarado bajo `AJUSTE_BCCH$fob_min_musd` SHALL usar el factor de la temporada julio–junio, y donde falte el dato del Banco Central, el factor típico (mediana del mismo mes en los `anios_tipico` años previos). El factor MUST quedar dentro de [`factor_min`, `factor_max`].

#### Scenario: Mes grande
- **WHEN** en enero de 2025 la cereza declaró US$ 1.896 millones y el Banco Central registra US$ 1.539 millones
- **THEN** el factor de la cereza en enero de 2025 es 0,812, igual para todos sus mercados

#### Scenario: Especie sin serie
- **WHEN** la especie es durazno y nectarín, mandarina o limón
- **THEN** el factor es 1 y el ajuste es «Sin ajuste»

### Requirement: Meses provisorios
Los últimos `AJUSTE_BCCH$meses_provisorio` meses con dato del Banco Central SHALL marcarse como provisorios. Si el factor de un mes provisorio queda fuera de [`factor_min`, `factor_max`], SHALL reemplazarse por el factor típico.

#### Scenario: Dato preliminar anómalo
- **WHEN** el Banco Central registra para el arándano en octubre de 2026 US$ 1,6 millones frente a US$ 4,6 millones declarados (factor 0,34, mes provisorio)
- **THEN** se usa el factor típico de octubre y el mes se marca «Factor típico»

### Requirement: Precio para entrenar y valor final
El panel SHALL guardar el precio declarado (`fob_kg_declarado`), el valor final (`fob_kg_final` = declarado × factor) y el precio del que aprende el modelo (`fob_kg`): el valor final en las especies de `AJUSTE_BCCH$entrena_ajustado` (kiwi, manzana, pera, palta) y el declarado en el resto.

#### Scenario: Cereza
- **WHEN** se construye el dataset
- **THEN** el `fob_kg` de la cereza es el declarado y su `fob_kg_final` es el declarado por el factor

#### Scenario: Kiwi
- **WHEN** se construye el dataset
- **THEN** el `fob_kg` del kiwi es igual a su `fob_kg_final`
