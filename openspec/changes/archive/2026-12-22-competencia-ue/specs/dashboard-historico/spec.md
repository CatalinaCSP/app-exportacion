## ADDED Requirements

### Requirement: Competencia en la Unión Europea
La pestaña Histórico SHALL mostrar, para la especie y los años elegidos, las toneladas que la UE importa por mes desde sus orígenes principales (columnas apiladas) y el precio en euros por kilo de cada origen (líneas, solo en meses con al menos 20 t), con Chile en el color de la marca. SHALL explicar que el precio es el valor de aduana en euros, comparable entre orígenes y no con el FOB chileno, y que no incluye al Reino Unido.

#### Scenario: Arándano
- **WHEN** el usuario elige arándano
- **THEN** ve las toneladas y el precio de Perú, Marruecos, Chile, Sudáfrica y el quinto origen

#### Scenario: Cereza
- **WHEN** el usuario elige cereza
- **THEN** ve una nota de que la cereza chilena casi no va a Europa y su competencia está en China

#### Scenario: Sin datos de Eurostat
- **WHEN** no existe `importaciones_ue.csv`
- **THEN** el panel dice que aún no hay datos y el resto de la pestaña funciona igual
