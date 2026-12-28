# dashboard-modelo Specification

## Purpose
Pestaña que explica en lenguaje simple qué tan bien predice el modelo y qué variables usa, para que el usuario sepa cuánto confiar en las estimaciones.

## Requirements

### Requirement: Resumen de desempeño
La pestaña SHALL explicar cómo se validó (orígenes, período y número de estimaciones), el error típico hacia adelante frente a suponer el precio del año anterior, la cobertura del rango calibrado fuera de muestra frente al objetivo de 80% y lo que el modelo no hace (anticipar quiebres de mercado).

#### Scenario: El modelo no mejora al ingenuo
- **WHEN** el error del modelo hacia adelante es parecido o mayor al de suponer el precio del año anterior
- **THEN** el resumen lo dice explícitamente y recomienda usar la estimación como referencia

### Requirement: Detalle
La pestaña SHALL mostrar el error por plazo desde hoy del modelo y de los dos métodos simples con el porcentaje de casos en que gana el modelo, el gráfico de precio real contra estimado para el mes actual y siguiente, la importancia de cada variable con nombres legibles y el error por especie.

#### Scenario: Nombres legibles
- **WHEN** se muestra la importancia de variables
- **THEN** cada variable aparece con su nombre en español (p. ej. "Precio mismo mes año anterior")

#### Scenario: Todas las estimaciones en el gráfico
- **WHEN** la validación tiene más de mil estimaciones del mes actual y siguiente
- **THEN** el gráfico de precio real contra estimado muestra todas, y al pasar el mouse por un punto se ven la especie, el mercado, el mes y ambos precios en formato chileno

### Requirement: Sesgo por especie
La tabla «Error por especie» de la pestaña Modelo SHALL tener la columna «Valor central frente al valor final», con la mediana de la diferencia y, en las especies con sesgo, de qué lado suele quedar (por ejemplo «−11%, suele quedar bajo»). Sin historial, la columna MUST NOT aparecer.

#### Scenario: Ciruela
- **WHEN** el usuario abre la pestaña Modelo
- **THEN** la fila de ciruela dice «−11%, suele quedar bajo»

#### Scenario: Modelo sin historial
- **WHEN** el modelo guardado no trae historial
- **THEN** la tabla no tiene esa columna
