## ADDED Requirements

### Requirement: Lectura en celulares
En una pantalla de 390 px de ancho, la página MUST NOT ser más ancha que la pantalla. Las tablas que no quepan SHALL desplazarse dentro de su panel.

#### Scenario: Celular
- **WHEN** el usuario abre la app en un celular de 390 px de ancho
- **THEN** la barra con la marca y el botón del menú cabe en la pantalla y la página no se desplaza hacia el lado

### Requirement: Texto de la marca de demostración
La portada MUST NOT hablar de «nuestros productores» ni de otros vínculos que la marca de demostración no tiene.

#### Scenario: Portada
- **WHEN** el usuario abre Inicio
- **THEN** la sección de servicios se titula «Para productores y exportadores»
