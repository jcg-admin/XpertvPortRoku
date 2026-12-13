BLD04: admisión independiente del ZIP histórico
================================================

XPR-W01-BUILD-0017-01; Assignment XPR-W01-A0001. Padre local
c52648c3d58fc224db22ec9c96d09a601068f5f4; referencia integrada
74992ee0e19e53abe13d359ea3be6316f422666b. El procedimiento original de
coord-0017 recuperó 926 archivos. No se sustituyó el padre local.

Hecho BLD04-0011-01: la política de admisión candidata deriva de la
adjudicación de coord-0017, no de la entrada del constructor. Fija el
SHA-256 de ambos perfiles y la revisión de sus objetos Git, el tamaño y
el SHA-256 histórico esperados. La política tiene su identidad fijada en
el consumidor. El constructor histórico y sus perfiles no cambian.
Construction y Validation se realizan mediante historical_builder.py en
un staging privado. Acceptance comprueba los bytes efectivos, incluso
si stdout anuncia éxito; Publication crea un enlace sin sobrescritura
sólo después de aceptar. No se utilizan los ZIP originales.

RED: 12 fallas en 13 pruebas de la implementación mínima de admisión.
GREEN: 13/13; regresión de 12+7 contratos. Dos admisiones reales y cuatro
controles negativos: perfil modificado, intercambio de perfil, resultado
ZIP estructuralmente válido de tamaño igual y hash distinto (inyectado
mediante doble de construcción), y destino existente. El candidato
alterno de fecha DOS reproduce el hash observado por Coordinación.
No es defecto del constructor histórico dentro de su alcance declarado.

Hecho BLD04-0011-02: el target shell independiente propuesto usa el
contrato XPR-W01-HIST-ZIP-0001; no necesita .NET. No se activa una ruta
compartida sin recepción. El resultado experimental Channel.zip se
mide para 74992ee0e19e53abe13d359ea3be6316f422666b y el perfil 2.0.50;
76 entradas, 1498949 bytes, SHA-256
``a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39``.
Es candidato medido, pendiente de autorización independiente. W02 debe
verificar el recurso lógico XuperTV-v3-fixed.zip, flags 1, Implementation
0 y los bytes exactos en cada Installer emitido; Bridge sin ese recurso.
No se compiló PE ni se ejecutaron bsc o brs.

Hecho R05-0011-01: dos remultiplexados FFmpeg desde wide-pmt.ts preservan
los PID 257 y 263 y la etiqueta spa; FFprobe confirma inversión de sus
ordinales. No demuestra contenido sonoro distinto (el original usa el
mismo tono), identidad permanente de PID entre productores ni respuesta
SceneGraph. El fallback tsidx en ApplyAudioChoice emplea el ordinal; la
hipótesis de selección retirada debe probarse con eventos reales.
Los dos originales y el informe se conservan en audio-originals/ y
audio-order-results.json (sin duplicar el medio fuente histórico).

Frontera: no hay runtime brs/bsc localizado; no se repiten adquisiciones
sin cambios de condiciones. Se conservan los programas PMT/PTS reales,
las ventanas HLS, las muestras PTS y los casos callback, CurPos y L01--L07.
R01--R05 abiertas; X01 deshabilitada; X02/X03 abiertas. No se acredita
N4 integral, N5, ejecución SceneGraph, renderizado Sphinx ni promoción.
