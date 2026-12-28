## ADDED Requirements

### Requirement: Sesgo del valor central
Cuando la especie elegida tiene sesgo según el historial de estimaciones (al menos 2 de cada 3 estimaciones del mismo lado del valor final y mediana a 5% o más), el aviso de confiabilidad de la pestaña Estimación SHALL decir de qué lado suele quedar el valor central, cuántas de cada 10 estimaciones quedaron de ese lado y la mediana de la diferencia. En especies sin sesgo o sin historial MUST NOT aparecer esa frase.

#### Scenario: Uva de mesa
- **WHEN** el usuario elige uva de mesa, que en las pruebas quedó bajo el valor final en 69% de las estimaciones con mediana −11%
- **THEN** el aviso dice que el valor central suele quedar bajo el valor final: 7 de cada 10 veces, en mediana 11%

#### Scenario: Manzana
- **WHEN** el usuario elige manzana, sin sesgo claro
- **THEN** el aviso no menciona sesgo
