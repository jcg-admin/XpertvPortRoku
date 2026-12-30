.. _xpr-act-0002:

=================================
Revisar la carrera del publicador
=================================

:Versión: 1.0.0
:Estado: registro operativo; sin promoción institucional.
:Identificador: XPR-ACT-0002

Asignación P0 vinculada a secure-workflow-publication y :ref:`xpr-dec-0002`. Responsable: XPR-COORD-01; ejecutor Security/DevOps, reviewer Quality independiente. Base del producto: bb6163d95589e973b64990cfd47fb166c1a6cde4; controlador congelado b061eb749d34ef4e95df8b91e0d95ecf10352cbf. Ownership: lectura del controlador congelado y arnés desechable fuera de la rama; sin edición ni publicación. Dependencias: reglas/pin/ambiente informados por Dirección y verify alojado PASS. DoD: reproducir con destino inicialmente ausente y creación concurrente antes de escribir; comprobar rechazo y preservación del OID ajeno, distinguir mock/local de GitHub, registrar evidencia y fallo bloqueante si procede. Relevo: base, punta, instrucciones, resultado, huella de evidencia y riesgo residual a Coordinación. No activar stage ni solicitar credenciales.

**Fuente.** Dirección informa la configuración y condiciona la etapa siguiente.
:doc:`/engineering/ci-cd`; :doc:`/project-management/dashboard-detail`.

POST: Security inspeccionó el controlador b061eb749d34ef4e95df8b91e0d95ecf10352cbf (workflow_recovery.py 131–141, publication.py y verify_pre_push). Dos carreras en Git bare local pasaron: destino creado antes de anunciar se rechaza por G02; creado después de anuncio cero, receive-pack rechaza y preserva el OID ajeno. Sin escritura remota. Revisión de referencias por Coordinación confirmó b061 y 3db25ca2, destino ausente. Se satisface el criterio de análisis de carrera para configurar/aprobar PAT bajo ancla congelada; no se autoriza merge ni se da por ejecutado stage. Revalidar referencias antes de PR/merge por riesgo residual de deriva entre referencias.

Evidencia reproducible posterior: d2a92f8066838362e7775f561e0b77fa9066b57a añade/registra 10/10 pruebas recovery Linux, incluidas dos carreras Git bare sobre las funciones del controlador congelado. No atribuirlo a GitHub ni a una credencial. Stage continúa esperando aprobación; no publicación.

POST 30 de diciembre: Dirección informa aprobación del publicador protegido, recuperación del workflow y merge manual del PR #41. Referencia experimental 708996ac8baa3ea83e4ad1a54757d0fe314dea0e comprobada; CI 52709920481 PASS sobre 96570e55. La revisión local histórica se conserva; la operación puntual ya no está pendiente de esa aprobación. Coordinación continúa PR #25/#28 en orden, con revalidación exacta de referencias y revisión independiente.

POST: PR #25 integrado en f8ccce6612d6661e1969bae09db5e59d33e89320;
verify-experiment (52716941219) y verify/cleanup (52717303258)
SUCCESS, referencia remota observada y orden de padres comprobado.
PR #28 continúa bajo su propio contrato, sin otorgar aceptación.

POST: PR #28 integrado en 1fe67699, el conflicto inicial no
alteró 65166f0d; recepción conciliada 52718211958, verificación
experimental 52718420380 y limpiezas 52718754332/52718997880
SUCCESS. Preserva el original; no amplía el acceso privilegiado.
