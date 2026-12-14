.. _xpr-architecture-current-architecture:

====================
Arquitectura vigente
====================

:Baseline de código: ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Referencia institucional activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Perspectiva: AS-IS del código candidato; inspección estática, sin promoción.

Esta página describe exclusivamente el código existente en el baseline.
La referencia institucional activa no se sustituye por este inventario.
No se deduce la arquitectura objetivo de la presencia de un componente,
ni se confunde un arnés experimental con una capacidad del canal.

El canal contiene MainScene, HomeScreen, SettingsScreen, SetupScreen,
DebugScreen y VideoPlayer; las tareas SceneGraph realizan operaciones de
Portal, transporte, adaptación y duración. El repositorio conserva también
Bridge e Installer Windows. Sus fuentes C# y los paquetes históricos no
acreditan ejecución nativa ni equivalencia integral.

Vistas y localizadores: :doc:`as-is-code-baseline`.
Flujos: :doc:`current-flows-persistence-and-operations`.
La evolución y las propuestas permanecen separadas en
:doc:`target-architecture-and-evolution`.

Vista de componentes: ``diagrams/as-is-components.puml``.
Vista de despliegue: ``diagrams/as-is-deployment.puml``.
Vista de paquetes: ``diagrams/as-is-packages.puml``.
Los tres renders nuevos permanecen pendientes de PlantUML.
