# XPR-W03-BUILD-0027-01 — Procedencia y recepción parcial

Referencia integrada 5a982c389cec4dac49448b258f5254cdfce6db62.
Hallazgo W03-27-H01: se localiza el TAR binario de Node 22.16.0; la
identidad publicada y los 4810 archivos/enlaces coinciden. Los archivos
regulares permiten escritura de grupo/otros; no hay inmutabilidad ni
firma de catálogo comprobada. Evidencia: host-provenance.json,
node-provenance.json y host-abi-current.json de inc-0012.

Hallazgo W03-27-H02: net48 1.0.3 recibido y verificado por el receptor
vigente. El lote conserva el SDK ausente. Evidencia: net48-receipt.json y
net48-lot-receipt.json. No se ejecutó código de las referencias.

Los seis avisos exactos permanecen pendientes, sin atribución de textos
no comprobados. Dos propuestas v2 de admisión conservan estado pendiente.
No se ejecutó instalación normal ni activación, no se repitieron
restauraciones o consumidores. Se recontrastaron sus árboles privados.

## Frontera

Dirección adjudica procedencia, ABI, custodia y disposición de avisos por
lote, distinguiendo uso interno y redistribución. Worker-03 comprueba
la instalación normal y activación sólo después de la adjudicación;
Worker-02/03 continúan cuatro PE cuando se reciba y admita el SDK.
No se modifica el verificador BLD07 ni sus registros históricos.
Autoridad documental propuesta: doc/channel/host-provenance.rst.
