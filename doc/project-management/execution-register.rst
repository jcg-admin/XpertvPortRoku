.. _xpr-project-management-execution-register:

==============================
Registro efectivo de ejecución
==============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base del corte de organización: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La autoridad histórica del tablero se conserva en :doc:`/project-management/dashboard-detail`. Esta vista conserva la población del corte histórico; las asignaciones de ejecución actuales se consultan en los registros de acciones enlazados al final.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Revisión
     - Estado
   * - coord-0031
     - Activa en el corte histórico, 1926 archivos y 988 registros
   * - fd0c16c
     - Candidato documental anterior, 2211 archivos y 1273 registros
   * - W01 inc-0016
     - 14 contratos reproducidos, 58 observaciones
   * - W02 inc-0015
     - Cuatro documentos de control; 45 postimágenes no verificadas
   * - W03 inc-0013
     - 35 caracterizaciones, seis RED, siete GREEN y 54 regresiones
   * - Reorganización documental
     - Rama independiente; no promoción

La transición se mide mediante :doc:`/engineering/document-disposition`.

Control operativo de caracterización
------------------------------------

La proyección JSON de caracterización histórica conserva 108 tareas y 21 contratos. Los seis estados
sin recepción y dos estados replanning no se convierten en aceptación.
El campo ``effective_scope_controls`` identifica la disposición posterior
de alcance; los títulos, criterios y rutas contractuales históricos
permanecen intactos. Véase :doc:`/project-management/planning/product-characterization`.

Asignaciones vigentes por alcance
--------------------------------

La autoridad para la siguiente etapa protegida es :ref:`xpr-dec-0002`;
el cumplimiento local de la revisión de carrera está en
:ref:`xpr-act-0002`. Stage estuvo pendiente en el corte anterior; posteriormente Dirección
informó aprobación, recuperación e integración de PR #41. CI alojada
52709920481 PASS sobre 96570e55; punta experimental 708996ac.
No constituye aceptación del producto. Las asignaciones explícitas de la ronda se consultan
en :ref:`xpr-act-0003` (BA), :ref:`xpr-act-0004` (Architecture),
:ref:`xpr-act-0005` (Quality), :ref:`xpr-act-0006` (Product) y
:ref:`xpr-act-0007` (Video/Audio). La auditoría complementaria, el
caso Search y la corrección documental están en :ref:`xpr-act-0008`,
:ref:`xpr-act-0009` y :ref:`xpr-act-0010`. ACT0005 permanece
pendiente de un libro reconstruido y verificado. El registro conserva los responsables,
rutas, criterios y límites; no se reemplaza el catálogo histórico de
tareas ni se suma evidencia de cohortes distintas.


Relevo operativo de Dirección
-----------------------------

Al 30 de diciembre, Coordinación recibe autorización acotada para
conciliar PR #25 y, después, PR #28. PM/BA conservan
``secure-workflow-publication`` como clave canónica y controlan la
dependencia y avance; Architecture revisa la conservación de ambas
extensiones de media.rst; DevOps/Security fijan base/head exactos y
verifican la genealogía sin excepciones generales; Quality revisa
independientemente los controles y CI del corte; Documentation
registra la integración y retiro sólo tras evidencia. No se abren
actividades duplicadas. En este corte la conciliación está en proceso,
no se adjudica el producto ni se modifica LAB-0013.

POST: PR #25 integrado en experimental f8ccce6612d6661e1969bae09db5e59d33e89320;
CI 52716941219 y limpieza 52717303258 SUCCESS comprobadas. PM
libera la dependencia de #25 para continuar #28; no da por
integrado #28 ni acepta producto en este corte.

POST: conciliación #28 integrada en 1fe67699ac5d828365cd5da1108f0329c3a84635,
preservando 65166f0d y el merge be025f25. Rechazo inicial por
conflicto conservado, recepción separada 52718211958, CI
52718420380 y limpiezas 52718754332/52718997880 SUCCESS.
Concluye esta recuperación puntual, no la cualificación del motor.

Hito privado LAB-0013 (rediseño integral)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se verificó construcción del Modelo B, versión 2.0.57, fuente
ed37803895fa044669894a659f7725e01dd01757 y herramientas
3ec1352192ae361a6d7503ff08c46ae3521056cf. PR #51 integrado en
6e1b4e62a9cc1b00234cf55d7f50263fbabd32c6, CI hospedada
52723355760 PASS y posmerge 52723902984 PASS.
Las dos fases tienen admisiones de packaging/supervised_lab
positivas sin bloqueos; construcción exit 0, CRC de ambos
archivos verificados y biblioteca embebida byte-idéntica.
El anfitrión distribuible contiene diez entradas (2,239,249 bytes)
y su biblioteca 149. La custodia y verificaciones completas de
identidad se conservan en el expediente privado; este registro
no contiene autoridades, huellas de distribuibles ni material
de instalación.

Estado: construcción verificada; runtime y cualificación física
NOT_RUN, instalación y publicación no ejecutadas. Mantener
LAB-0010 a LAB-0012 inmutables. Los 23 P0 de las 27 etiquetas
(19 claves canónicas) siguen abiertos para aceptación integral.
La ausencia de defecto P0 local confirmado en las poblaciones
verificadas no acredita todos los criterios. Véase
:doc:`/requirements/traceability` y :ref:`xpr-redesign-physical-extension`
para observar el resultado por equipo sólo tras autorización
separada de instalación.
