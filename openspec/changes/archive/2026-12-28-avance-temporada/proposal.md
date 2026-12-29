# Proposal

## Why

Un productor o exportador quiere saber cómo va la temporada: cuánto se lleva embarcado de su fruta y a qué mercados, frente a la temporada anterior. La app tiene los kilos por mercado y mes, pero no los suma por temporada.

Antes de agregarlo se comprobó si el volumen anticipa el precio, porque un panel así invita a leerlo como «más volumen = menor precio». En los datos no lo anticipa: la correlación entre el cambio de volumen y el de precio de temporadas completas, por especie y mercado, es −0,07 (1.653 casos), y la del volumen de los tres primeros meses con el precio del resto de la temporada es +0,12 (434 casos). Por eso el panel se presenta como contexto y lo dice.

(También se intentó usar precios mayoristas en EE.UU. del USDA como señal adelantada; su historia pide una clave que no se pudo obtener, y las series de precios a consumidor del BLS tienen años sin datos. Quedó sin hacer.)

## What Changes

- **Estimación:** panel «Avance de la temporada AAAA-AA», después de la referencia por variedad. Para la especie elegida: toneladas de la temporada en curso hasta el último mes con datos y de los mismos meses de la temporada anterior, por mercado (los 6 de mayor volumen, el mercado elegido si no está entre ellos, «Otros mercados» y «Total»), con la variación.
- Una línea de resumen con el total, la variación y qué parte de su total llevaba la temporada anterior a esa altura; si era menos del 10%, avisa que la temporada recién empieza.
- Nota: es contexto, no una señal de precio; los meses que vienen de ODEPA son provisorios.
- Inicio de temporada por especie en `INICIO_TEMPORADA` (`R/config.R`): septiembre en cereza, uva, arándano, ciruela y durazno; julio en palta; enero en el resto.
- **Sin cambios al modelo ni a los datos.**

## Capabilities

### New Capabilities
- (ninguna)

### Modified Capabilities
- `dashboard-estimacion`: se agregan los requisitos «Avance de la temporada», «Cortes del avance de la temporada» y «Lectura del avance de la temporada».

## Impact

- `R/config.R`, `R/temporada.R` (nuevo: `avance_temporada()`), `modules/mod_prediccion.R`, `www/css/estilos.css`, `tests/test_app.R`, README y metodología.
