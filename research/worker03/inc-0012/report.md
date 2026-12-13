# XPR-W03-BUILD-0027-01 — Inc-0012

Se recuperó coord-0027 y se verificó la autoridad BLD07 externa (12 actividades,
668 registros). Se conservan el Assignment Contract y el padre inc-0011. No se
aplican patches AP/PE obsoletos ni se repite la restauración privada, los arneses,
las construcciones ZIP o la resolución Python previamente bloqueada.

## Avance técnico

- Distribución anfitriona recuperada: caché NVM de Node 22.16.0 Linux x64,
  54,799,832 bytes, SHA-256
  `fb870226119d47378fa9c92c4535389c72dae14fcc7b47e6fdcc82c43de5a547`,
  coincide con https://nodejs.org/en/blog/release/v22.16.0 (2025-05-21).
  Se contrastan 4807 archivos y tres enlaces, todos coincidentes. npm contiene
  2379 archivos originales sin extras internos. Existen 15819 archivos/enlaces
  adicionales fuera del conjunto original. Los 4807 archivos permiten
  escritura de grupo/otros. No se valida firma del catálogo, origen de las
  bibliotecas nativas ni resistencia a cambios concurrentes.
- Se observan Node/npm 22.16.0/10.9.2 y las siete bibliotecas ELF con huellas
  iguales a inc-0011. Los árboles privados brs/bsc conservan 2046/2643 entradas
  y sus SHA-256, los locks y 187/103 instancias, sin reinstalación.
- Se corrige la referencia de procedencia de anfitrión en las propuestas v2,
  diferenciándola del recibo npm. No se emiten aprobaciones. Las seis licencias
  con aviso exacto pendiente se contrastan con los tarballs y consultas de
  referencias exactas no recuperables vía web. La etiqueta WTFPL se preserva;
  no se inventan avisos. Dirección debe disponer uso interno y redistribución.
- Nuevo original net48 1.0.3 recibido desde Library: 20,997,929 bytes y SHA-256
  `8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2`.
  374 miembros, 237 DLL, CRC correcto. Firma presente pero no comprobada.
  Ocho referencias explícitas únicas presentes, seis Bridge y siete Installer
  (cinco compartidas), con SHA-256 y tamaño. El receptor activo devuelve 2
  por cobertura incompleta, 1/2 original verificado; SDK faltante. No se
  ejecutan targets ni se instala el paquete. La distribución anfitriona Node
  no se agrega a los 287 originales; 249/287 verificados, incluidos 248 npm
  previamente acreditados, 38 pendientes. No nuevos PE.

## Verificación y documentación

Once contratos nuevos (8 de auditoría de insumos y 3 de propuestas) pasan.
Se conserva la propuesta de autoridad RST y hallazgo workspace con dos rutas
nuevas, exactas, sin tocar fuentes compartidas. En clon experimental, los
productos se registran contra sus objetos efectivos; 12 actividades y 670
registros, 668 previos preservados. Política BLD07 sin cambios. La propuesta
requiere aceptación y enlace en el índice Sphinx, sin copiar manifiestos.
No se ejecutó Sphinx. Los originales y cachés no forman parte del Delta.

## Frontera

Dirección debe adjudicar los seis avisos exactos o su disposición específica,
procedencia/ABI, custodia, uso interno, redistribución y activación por lote.
Las huellas de propuestas no son autorizaciones. Sólo tras adjudicación
externa, verificar entrada normal y activación en destino nuevo/sesión limpia.
No repetir consumidores privados; L01–L07 mantienen precondiciones. SDK
8.0.428 pendiente; ejecutar cuatro PE cuando se satisfaga su admisión. Python
3.13 sin lock operativo, histórico preservado. Q01–Q03 parciales; X01
deshabilitada, X02 abierta P0, X03 abierta y W03-C5-04 abierta. No N4 integral,
N5 ni promoción canónica.
