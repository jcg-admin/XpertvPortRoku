.. _xpr-project-management-risk-list:

============================
Registro de riesgos técnicos
============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Riesgos candidatos recuperados de fronteras reales; no se atribuye probabilidad numérica sin datos.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Riesgo
     - Consecuencia
     - Control
   * - Eventos sin identidad de intento
     - Consumo de intención nueva o ready repetido
     - SK05/AT04; no modificar interfaz sin adjudicación
   * - Inventario no atómico
     - Índice e inventario de distintas observaciones
     - AT03; falta cualificación nativa
   * - Revocación durante publicación
     - Paquete provisional invalidado
     - D04 inc-0015 reportado, no verificado
   * - Admisión de dependencias
     - Permisos contradictorios y TOCTOU
     - W03 inc-0013 candidato; autorización pendiente
   * - Migración de documentos
     - Pérdida de rutas registradas
     - Matriz, referencias, BLD07 y recuperación

Véase :doc:`/quality/qualification-register`.
