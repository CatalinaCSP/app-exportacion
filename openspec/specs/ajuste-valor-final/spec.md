# ajuste-valor-final Specification

## Purpose

Corregir el FOB declarado en los DUS, que en consignación es una estimación del exportador, con el valor final por especie, mercado y mes que registra ODEPA (incluye los Informes de Variación de Valor). Es la verdad contra la que se valida el modelo y el precio del que aprenden las especies de `AJUSTE$entrena_ajustado`.

## Requirements

### Requirement: Serie de valor final de ODEPA
El sistema SHALL guardar en `data/raw/odepa_historico/valor_final_odepa.csv` el FOB y los kilos por especie, país y mes de todas las hojas del Excel «Exportaciones» del Boletín de fruta (desde 2015). SHALL reescribirlo solo si aparecen meses nuevos o si algún especie-mes (total nacional) de al menos `AJUSTE$valor_min_musd` US$ millones cambió más que `AJUSTE$tolerancia_revision`. Si ODEPA no responde, SHALL conservar lo guardado y seguir.

#### Scenario: Revisión mínima
- **WHEN** el boletín nuevo difiere del guardado en menos de `AJUSTE$tolerancia_revision` en todos los especie-mes de al menos `valor_min_musd`, y no trae meses nuevos
- **THEN** no se reescribe el archivo guardado

#### Scenario: ODEPA caído
- **WHEN** ODEPA no responde y hay una serie guardada
- **THEN** se avisa «ODEPA no disponible», se usa la serie guardada y la actualización continúa

### Requirement: Factor de ajuste por mercado
Para cada especie-mercado-mes, el sistema SHALL calcular:
- el factor nacional: el FOB de ODEPA dividido por el FOB declarado en los DUS de todos los países, o el de la temporada julio–junio si el mes declaró menos de `AJUSTE$fob_min_musd`;
- el factor del mercado: (FOB de ODEPA de los países del mercado + K × factor nacional) / (FOB declarado del mercado + K), con K = `AJUSTE$k_mercado_musd` US$ millones.

Ambos factores MUST quedar dentro de [`factor_min`, `factor_max`]. El valor final del mercado SHALL ser el FOB declarado por el factor del mercado.

#### Scenario: Mercado grande
- **WHEN** en enero de 2025 la cereza a China declaró unos US$ 1.700 millones y ODEPA registra para China unos US$ 1.390 millones
- **THEN** el valor final de la cereza a China en enero de 2025 difiere menos de 0,1% del de ODEPA

#### Scenario: Mercado chico
- **WHEN** un mercado-mes declaró mucho menos de US$ 1 millón
- **THEN** su factor queda cerca del factor nacional de la especie en ese mes

#### Scenario: Especies sin serie en el Banco Central
- **WHEN** la especie es durazno y nectarín, mandarina o limón
- **THEN** su precio también se ajusta con el valor final de ODEPA

### Requirement: Meses sin valor final
Los últimos `AJUSTE$meses_provisorio` meses del boletín, y los posteriores, SHALL usar el factor típico y marcarse «Factor típico»: la mediana del factor del mismo mes del año en los `anios_tipico` años previos en ese especie-mercado o, si no hay, la del factor nacional (1 si tampoco hay). El resto SHALL marcarse «ODEPA». Si no hay serie de ODEPA guardada, el factor SHALL ser 1 y el ajuste «Sin ajuste».

#### Scenario: Meses recientes
- **WHEN** el boletín llega hasta noviembre de 2026
- **THEN** desde junio de 2026 todos los meses usan el factor típico, porque ODEPA aún no tiene sus IVV

### Requirement: Precio para entrenar y valor final
El panel SHALL guardar el precio declarado (`fob_kg_declarado`), el valor final (`fob_kg_final` = declarado × factor del mercado), el factor del mercado (`factor`), el nacional (`factor_nacional`) y el precio del que aprende el modelo (`fob_kg`). `fob_kg` SHALL ser el valor final en las especies de `AJUSTE$entrena_ajustado` (kiwi, manzana, pera, palta, mandarina, durazno y nectarín) y el declarado en el resto.

#### Scenario: Cereza
- **WHEN** se construye el dataset
- **THEN** el `fob_kg` de la cereza es el declarado y su `fob_kg_final` es el declarado por el factor del mercado

#### Scenario: Mandarina
- **WHEN** se construye el dataset
- **THEN** el `fob_kg` de la mandarina es igual a su `fob_kg_final`
