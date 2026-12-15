Caracterización directa de Bridge e Installer
============================================

Estado: ``AUTHORED_NOT_COMPILED_NOT_EXECUTED``. Candidato de pruebas;
no constituye un nuevo producto auxiliar ni un resultado de ejecución.

Las dos fuentes C# del producto se enlazan como entradas de compilación.
No se copian ni se reimplementan sus métodos. Un punto de entrada de
pruebas invoca los métodos estáticos privados por reflexión; no crea
formularios ni inicia el programa, servidores, FFmpeg o procesos.
Se usa un ejecutor mínimo con salida distinta de cero si falla un caso,
sin introducir un framework o paquetes nuevos. La sintaxis C# 5 y net48
corresponden a build/profile.json. Este proyecto no sustituye los perfiles
productivos, sus referencias exactas o sus recursos embebidos.

Fuente de referencia: 4fa14317987e1626d49299798b846b22b5f30610.

* XuperTvBridge.cs: SHA-256
  6a9b4b19db2e5960cd32cb2a60c73c68027770dd347c69410a2beab26c43f2a6.
  Métodos SanitizeIsoLang (284-298), AudioMap (318-356).
* XuperTvInstaller.cs: SHA-256
  1a6bd1ddd61956c98f8e0e8961bb7e709212fd3f553a13f5d8e7d500f670c733.
  IsAdmittedUpdateSource (531-537), ReadUpdateBytes (551-564),
  UpdateManifestVersion (589-604).

El punto de entrada del proyecto selecciona DesktopCharacterization.Main.
No se incluye el ZIP de distribución: las pruebas no acreditan la versión
embebida ni el comportamiento de MainForm en Windows STA. La sintaxis de
URL no prueba autenticación ni autoridad de actualización. Los datos son
sintéticos, las lecturas de descarga son MemoryStream y no hay tráfico.
No se prueba AudioMap como si fuera selección real de pistas o continuidad
sonora. Los ejecutables distribuidos no se identifican con esta compilación
sin evidencia independiente de equivalencia de fuentes y artefactos.

Ejecución condicionada
----------------------

Con autorización explícita de compilación y ejecución de estas pruebas,
usar Windows aislado con el SDK 8.0.428 y las referencias net48 aprobadas.
Verificar primero hashes de las fuentes, disponibilidad de herramientas,
resolución exclusivamente local de referencias y ausencia de red. No
restaurar paquetes desde internet ni instalar herramientas por esta tarea.
Compilar el proyecto sólo después de establecer esas precondiciones y
registrar comando, compilador, dependencias, hashes y salida. Ejecutar
únicamente el binario de pruebas generado. Registrar cada caso, código de
salida y cualquier excepción. No ejecutar los EXE originales. No se han
realizado estos pasos en el entorno actual.

Procedencia metodológica
-------------------------

* maestro-roku 0.72.0: bsconfig-test.json y
  src/source/tests/BaseTestSuite.spec.bs, aislamiento de dependencias.
* playlet 0.48.11: playlet-lib/src/components/VideoPlayerDev/tests/
  VideoPlayerDevSeam.spec.bs, ejercicio del coordinador real;
  playlet-lib/src/source/components/tests/JobSystem.spec.bs, cancelación.
* dd-sdk-roku 1.7.0: test/source/tests/core/Test__WriterTask.bs,
  pruebas de efectos del componente real y limpieza.

Se adoptan prácticas, no código ni dependencias de esos proyectos.
La siguiente ampliación deberá reutilizar los arneses C# históricos y
probar límites reales de sesión, propietario, cancelación, CRC y admisión
ZIP. La ejecución nativa, transporte, FFmpeg, instalación, OTA y uso de
Roku permanecen reservados hasta autorización específica.
