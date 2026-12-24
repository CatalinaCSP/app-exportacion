## MODIFIED Requirements

### Requirement: Validación realista
El sistema SHALL validar el modelo simulando el uso del dashboard:
- desde orígenes cada 2 meses desde julio de 2017, entrenar solo con los datos disponibles a esa fecha;
- pronosticar 12 meses con volumen supuesto y pronóstico recursivo;
- comparar con el valor final por mercado (`fob_kg_final`), con el valor final del mismo mes del año anterior y con el último conocido.

En cada origen, los últimos `AJUSTE$meses_provisorio` meses MUST usar el factor típico conocido en ese momento, no el factor real. Ese factor típico es la mediana del mismo mes del año en ese especie-mercado o, si no hay, la nacional, calculada solo con factores ya definitivos en el origen. Los resultados MUST guardarse con el modelo, expresados por plazo desde hoy (considerando el atraso de Aduanas).

#### Scenario: Cifras por plazo
- **WHEN** termina el entrenamiento
- **THEN** el modelo guarda el error por plazo de los tres métodos contra el valor final, el error típico por especie-mercado y la cobertura del rango fuera de muestra

#### Scenario: Sin información futura
- **WHEN** se valida desde febrero de 2025
- **THEN** el factor de la cereza a China en febrero de 2025 es el típico de febrero y no el real, y los factores de los meses con más de `AJUSTE$meses_provisorio` meses en el origen son los reales
