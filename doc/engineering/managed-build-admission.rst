Admisión de entradas y salidas administradas
============================================

XPR-W03-BUILD-0021-01, BLD03/BLD05 conciliadas en coord-0025.
Los cuatro proyectos, propiedades, receta y staging pertenecen a W02.
``managed_build.py`` vincula autorizaciones de coord-0020, reutiliza
``stage_sdk.py`` y delega el control posterior al build en
``output_contract_v2.py`` de W02 inc-0012. No crea otro lector PE/CLR.

F02 se conserva resuelto en su alcance estructural PE32. La corrección
propuesta para el verificador histórico de inc-0011 no se aplica.
Los cuatro tamaños anómalos se rechazan por v2; la adaptación de
las expectativas de diagnóstico no altera los estímulos. Se preserva
la identidad de output_contract.py y de los verificadores anteriores.

Los staging optimized y diagnostic de Installer usan exclusivamente
la autorización de coord-0020 para 74992ee0e19e53abe13d359ea3be6316f422666b,
versión 2.0.50 y Channel.zip de 1498949 bytes. Bridge se prepara sin
recurso. Los cuatro staging están verificados; no se emitió PE.
La fachada no acredita procedencia ni compilación.

Pendientes: SDK y net48 autorizados; evaluación MSBuild y Csc, PE/CIL,
atributos, referencias, recursos y dos ejecuciones independientes por
perfil. No se ejecutan originales ni se exige que nuevos PE repliquen
offsets históricos. X02 sigue abierta; no se reabre F02.


Nota de cualificación XPR-TSK-ASIS-Q02-02
-----------------------------------------

La admisión de compilación debe preceder a la ejecución de herramientas. La presencia de SDK, referencias o hashes no autoriza una nueva construcción.

Referencia: ``XPR-TSK-ASIS-Q02-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
