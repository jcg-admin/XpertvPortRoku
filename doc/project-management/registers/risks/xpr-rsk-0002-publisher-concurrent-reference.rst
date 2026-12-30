.. _xpr-rsk-0002:

==========================================
Referencia concurrente durante publicación
==========================================

:Versión: 1.0.0
:Estado: registro operativo; sin promoción institucional.
:Identificador: XPR-RSK-0002

Riesgo P0 abierto: entre comprobar un destino inexistente y publicar, otro actor podría crear la referencia; el publicador congelado debe caracterizarse antes de habilitar stage. Resultado local del adaptador c5c52cfb no acredita el controlador vigente ni permisos alojados. Mitigación: acción :ref:`xpr-act-0002`, no emitir credencial y no modificar referencia. Dueño: Security/DevOps; revisión Quality.

**Fuente.** Dirección informa la configuración y condiciona la etapa siguiente.
:doc:`/engineering/ci-cd`; :doc:`/project-management/dashboard-detail`.

POST: dos casos negativos locales controlados; riesgo de reemplazo concurrente de la misma referencia mitigado en b061. Permanece riesgo de deriva entre referencias distintas; revalidar ancla y destino antes de abrir PR o merge. No se cierra riesgo ni se infiere seguridad alojada.

POST 30 de diciembre: el incidente puntual de recuperación no cierra el riesgo. Se verificó punta experimental 708996ac y CI 52709920481; al conciliar #25/#28 revalidar base y head exactos, impedir force push, conservar OID y retirar sólo referencias cuya ascendencia esté demostrada. Auto-merge por PR no sustituye los checks ni revisión requerida.
