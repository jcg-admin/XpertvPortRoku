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

Ampliación de contratos ZIP y audio
----------------------------------

La suite añade el escenario de seis pistas de inc-0016 y 16 casos de
``population.json`` de inc-0018 (revisión
``d20d0d95cf3c0859026b6e542bcc14a6ad467123``). Los 16 ZIP sintéticos
se verifican por tamaño y SHA-256 antes de invocar los métodos privados
reales ``VerifyUpdateIdentity`` y ``ValidateUpdatePackage``, usando los
límites reales ``UpdateLimits``. Los dos casos de identidad sólo prueban
el método de identidad. El objeto UpdateAuthority de prueba no constituye
una autoridad de actualización real. No se crea MainForm ni se extrae ZIP.

Los casos trailing, concatenated y truncated-eob exigen rechazo. El
arnés histórico extraído los aceptaba, pero el comportamiento de la fuente
actual bajo .NET Framework permanece sin ejecutar. No se incorporó el
prototipo del analizador DEFLATE. Cuatro casos válidos y doce inválidos
constituyen expectativas, no resultados observados.

El ejecutable requiere un argumento: ruta absoluta de un directorio
privado que contenga los 16 ZIP originales de inc-0018. Sin el argumento
la suite informa NOT_RUN para los casos ZIP y devuelve 2 si los demás
casos pasan (1 si fallan). Los ZIP no se agregan al repositorio común ni
se cambian de extensión; se recuperan desde la genealogía privada
verificada de Worker-02. El código de salida cero sólo es posible si
se ejecutan todos los casos y no hay fallas. No se habilita la ejecución
por el simple hecho de escribir los tests.

Se mantiene la revalidación de publicación provisional como propuesta
pendiente de un contrato ejecutable de concurrencia. No se confunde la
segunda comprobación de vigencia con una publicación atómica.
