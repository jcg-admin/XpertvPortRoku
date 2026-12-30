.. _xpr-act-0005:

===============================
Verificar proyección de gestión
===============================

:Versión: 1.0.0
:Estado: PRE operativo; sin aceptación.
:Identificador: XPR-ACT-0005

Responsable: XPR-COORD-01. Ejecutor: Quality, activate_media. Revisor: PM/BA independiente.
Base: bb6163d95589e973b64990cfd47fb166c1a6cde4.
Dependencias: documentos y registros canónicos, asignación bajo
``.agents/context/assignment-template.md``; prioridad P0 de Dirección
para video y audio nativo. No modificar producto hasta registrar
responsable, reserva y criterio.

Alcance reservado: herramienta de proyección existente y su prueba aislada; no reservar fuentes productivas.
DoD: Comprobar que las vistas derivan de fuentes y distinguen estado, procedencia y no ejecución; fallar ante dato faltante. Identificar ruta exacta antes de escribir y entregar prueba reproducible.

Relevo: SHA base/punta y huella de mbox, archivos, controles y evidencia
negativa; NOT_RUN donde aplique, revisión independiente antes de
integración. Destino: rama documental revisada bajo Coordinación;
no autoriza publicación, empaque o ejecución física.

Estado al corte: revisión en curso; falta salida comprobada del proyector. No se declara PASS, cierre ni mejora de cobertura.

Avance sobre d62cba7f: el modelo produjo 63 hojas y 11902 filas,
320 rutas auditadas, 493 unidades y 233 pendientes; persiste la
limitación de ancestro no disponible. Escritor y verificación de
libro pendientes; no se cierra ACT0005 ni se publican resultados.

Bloqueo comprobado: modelo 63 hojas/11902 filas (vista previa por
ancestro no disponible); escritor y recálculo PASS. Verificador
estricto FAIL: Modular Backlog M43 contiene 38860 unidades UTF-16
y Sprint Backlog I10 35927, superiores a 32767; LibreOffice retiene
sólo 32767. No publicar libro inválido ni truncar JSON autoritativo.

PRE de reparación P0: Quality/Build (activate_media), verificador
independiente XPR-COORD-01. Base d62cba7f y resultado de ejecución
anterior. Reserva exclusivamente .agents/tools/project_management.py,
project_management_verify_workbook.py, project_management_text_continuation.py
y pruebas correspondientes. Conservar texto lógico completo, primera
porción representable y hoja generada Text Continuations con clave de
hoja/fila/campo/registro/parte, reconstrucción exacta y ordenada.
DoD: prueba RED/GREEN del límite y verificador de reconstrucción
estricta incluyendo parte faltante/alterada/duplicada; conservar
población lógica y fórmulas, no cambiar denominadores ni convertir
apéndice en autoridad. Regenerar y verificar realmente en revisión
exacta nueva; no publicar hasta PASS. Dependencias: escritor y
recalculador locales disponibles y modelo actual. Relevo: mbox,
SHA, libro/recibo privado si válido y limitaciones.

POST técnico aislado a1cb69396: verificador estricto PASS, 64 hojas (incluye Text Continuations), 122862 celdas de datos, 166 fórmulas, cero errores; dos continuaciones lógicas reconstruidas exactas. Modelo 11904 filas, las 11902 originales y dos derivadas, sin cambiar denominadores. Ancestro continúa no disponible; el libro del último corte integrado debe regenerarse y verificarse antes de entrega. No se otorga aceptación ni se publica el libro de prueba.
