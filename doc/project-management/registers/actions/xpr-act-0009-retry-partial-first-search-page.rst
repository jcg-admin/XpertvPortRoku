.. _xpr-act-0009:

=====================================
Reintentar la primera página parcial
=====================================

:Versión: 1.0.0
:Estado: PRE operativo; sin aceptación.
:Identificador: XPR-ACT-0009

Responsable XPR-COORD-01; ejecutor Network/Portal/Catalog, activate_catalog;
revisión Quality independiente. Base d62cba7f. Prioridad P1 tras
controles P0 de video/audio. Reserva exclusiva SearchCatalog.brs,
run_search_result_owner.mjs y SearchResultOwnerTests, fase dirigida
partial-group-green. Confirmar localizadores exactos antes de editar.
Dependencias: contrato existente de catálogo, arnés local y
``.agents/context/assignment-template.md``.

Hipótesis: ante primera página con un grupo inválido y filas válidas,
el cursor avanza y la siguiente demanda omite el grupo fallido.
DoD: reproducir, corregir sólo con RED real y GREEN sobre callback
productivo; la siguiente demanda reintenta página 1, preserva filas y
foco, ignora aviso tardío ajeno y conserva comportamiento de páginas
posteriores, vacías y restringidas. No usar proveedor ni datos reales.

Relevo: SHA base/punta, evidencia dirigida y vecina, mbox y huella,
límites y revisión independiente. Sin aceptación, publicación,
instalación, ejecución física ni cambio a stage.
