# XPR-W03-NATIVE-0011-01 — candidato AP01–AP03

Se conserva el padre real inc-0004 (ba0f444f09a862e7ea6408b446484a491682437e), ya publicado. La adenda menciona inc-0003; no se regenera ni se reescribe ninguno. El incremento inc-0005 queda pendiente de conciliación por Coordinación.

## Q01

Sobre xpr-integrated-0009 se preparó un patch de siete rutas, sin modificar fuentes compartidas activas. AP01: despacho explícito de descubrimiento, adquisición directa, verificación e instalación por lote. La adquisición utiliza acquire_x02.py y las URL/hashes adjudicados; la instalación utiliza offline_provision.py, incluida autorización externa y staging. AP02: descubrir SDK por DOTNET_ROOT, PATH y rutas nativas/privadas; comparar global.json y compiler.sha256, registrar --version, --list-sdks, --list-runtimes y --info; conservar DOTNET_ROOT explícito cuando no hay candidato exacto. La selección es diagnóstica y no sustituye autorización o ABI. AP03: node-tools.sh delega a un único consumidor. El modo histórico sin argumentos o solo destino falla cerrado; bootstrap reenvía argumentos y se propone actualizar documentación. No hay adquisición online silenciosa ni instalación npm sin controles de custodia. Destinos por lote requieren activación explícita; no se acredita integración de los consumidores legacy ni instalación nativa existente.

RED: 8 fallos de 12 pruebas. GREEN: 12/12 con fixtures de SDK y receptores sustituidos. Se ejecutó además el receptor auténtico con una huella de autorización incorrecta: código 1, destino no creado. No se repitieron 33 controles de custodia ni 22 de gobernanza. Los locks y receptores vigentes permanecen intactos. Se documentan preimágenes y postimágenes en candidate-identity.json; aplicar solo tras conciliación y comprobar las huellas, con git apply --unidiff-zero.

Descubrimiento real: no se encontró dotnet en las raíces acotadas ni brs/bsc o python3.12. Node v22.16.0, npm 10.9.2 y uv 0.10.0 no corresponden al lock. No se localizaron paquetes net48 en la ruta NuGet de usuario comprobada. No se repitieron adquisiciones fallidas sin cambio de condiciones. Se preserva el recibo de 34 originales de inc-0004; no se incluyen bytes de terceros, no se publican ni se instalan. No se obtiene nueva autorización. La compatibilidad ABI y los tags internos de ruedas reales permanecen abiertos. El candidato Python de inc-0004 permanece independiente y sin integración activa.

## Q02 y Q03

Se preservan seis identidades ZIP y cuatro PE pendientes. Sin SDK/net48/bsc conformes no se ejecutaron nuevas construcciones. No se ejecutaron casos callback, CurPos, lease ni arneses C# por falta de runtime cualificado. Los resultados previos no se contabilizan como nuevos. X01–X03 abiertas; X02 P0; no N5, promoción canónica, escritura remota o OTA.

## Adjudicación solicitada

Conciliar las siete rutas del patch y el padre inc-0004; decidir migración de invocaciones legacy, activación explícita de destinos por lote y autorización anfitriona para instalaciones nativas detectadas. Los controles de instalación se preservan mediante el receptor vigente; no se propone una nueva autoridad. Coordinar los insumos faltantes con W01 y W02.
