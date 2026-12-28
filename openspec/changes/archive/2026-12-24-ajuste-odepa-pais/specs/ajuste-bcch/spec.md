## REMOVED Requirements

### Requirement: Serie del Banco Central
**Reason**: El valor final se toma de ODEPA, que trae lo mismo por temporada que el Banco Central, pero por país y para las 11 especies.
**Migration**: Ver `ajuste-valor-final` («Serie de valor final de ODEPA»). Se eliminan `R/fuente_bcch_exportaciones.R` y `data/raw/bcch/exportaciones_fruta.csv`.

### Requirement: Factor de ajuste
**Reason**: El factor pasa a ser por especie-mercado-mes, con el valor final de ODEPA.
**Migration**: Ver `ajuste-valor-final` («Factor de ajuste por mercado»).

### Requirement: Meses provisorios
**Reason**: En los últimos meses ODEPA aún no tiene los IVV; se usa siempre el factor típico.
**Migration**: Ver `ajuste-valor-final` («Meses sin valor final»).

### Requirement: Precio para entrenar y valor final
**Reason**: Pasa a `ajuste-valor-final`, con mandarina y durazno entre las especies que aprenden del valor final.
**Migration**: Ver `ajuste-valor-final` («Precio para entrenar y valor final»). `AJUSTE_BCCH` pasa a llamarse `AJUSTE`.
