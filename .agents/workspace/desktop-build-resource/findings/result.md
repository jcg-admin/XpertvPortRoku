# Recepción coord-0016

42 postimágenes, 18 checksums, 13 pruebas reproducidas, informe CLR idéntico. Se preservan 19/27 métodos preparados. No se ejecutó C# ni se acredita N4/N5.

W02 inc-0011: el verificador anterior admite flags distintos de 1 y un
directorio CLR desbordado. RED: seis fallas y dos controles Bridge
ausentes; GREEN: nueve contratos y después diez con autorización por
revisión/perfil. Sólo PE32 histórico y mutaciones de fixtures; no
compilación, no publicación de PE candidato. Ver desktop_delta.rst y
research/worker02/inc-0011/.

Coordinación: XPR-BLD-CLR-F02, longitud declarada del stream #~ igual a cero aceptada por check_bridge. Ver .agents/workspace/desktop-build-resource/runs/coord-0019/bridge-metadata-probe.json. No se acredita ejecución C#.

W02 inc-0012: XPR-BLD-CLR-F02 reproducido byte por byte. RED: 12 pruebas, 14 fallas de aserción; GREEN 12/12 y 10/10 regresiones anteriores también bajo python -O. Se añadió validación de límites de encabezados, streams y filas antes de ManagedImage; PE32 de alcance limitado, no validador semántico general. Preparación de tres contratos restantes mediante dos sucesores semánticos de cierre y Main mantenible con configuración/OTA omitidas; 27/27 preparados, sin ejecución ni equivalencia CIL histórica. No se activa candidato W03 ni se modifica producción; ver doc/architecture/desktop-delta.rst y research/worker02/inc-0012/.

W02 inc-0013: restauración privada SDK 8.0.428/net48 1.0.3, 8/8 compilaciones Roslyn e identidades PE/CLR/CIL idénticas a coord-0028; 4 evaluaciones MSBuild, Restore bloqueado por NuGet-Migrations. Cinco controles Bridge y 14 léxicos ejecutados; F04 observado con sucesor sustituido. InstallerUpdateDirected RED 9/11, dos contratos satisfactorios; cinco arneses STA compilados, no ejecutados. Véase doc/architecture/desktop-delta.rst y research/worker02/inc-0013/. Preservar los registros anteriores y registrar evidencia contra el commit efectivo después de recepción.

## coord-0030

XDG_RUNTIME_DIR privado resuelve NuGet-Migrations en este ambiente; Restore y Build 8/8, cuatro pares, 682 CIL iguales, PE distintos de Roslyn. Se preservan F04 y RED del Installer, con autoridad dirigida D04. No OTA ni X01. Ver research/runs/coord-0030/.
