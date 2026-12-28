## ADDED Requirements

### Requirement: Sesgo por especie
La tabla «Error por especie» de la pestaña Modelo SHALL tener la columna «Valor central frente al valor final», con la mediana de la diferencia y, en las especies con sesgo, de qué lado suele quedar (por ejemplo «−11%, suele quedar bajo»). Sin historial, la columna MUST NOT aparecer.

#### Scenario: Ciruela
- **WHEN** el usuario abre la pestaña Modelo
- **THEN** la fila de ciruela dice «−11%, suele quedar bajo»

#### Scenario: Modelo sin historial
- **WHEN** el modelo guardado no trae historial
- **THEN** la tabla no tiene esa columna
