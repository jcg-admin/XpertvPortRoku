# XPR-W03-BUILD-0021-01 — Integración modular

Base exacta: `8d7b9184ccb448ec190f3d6b4b0e9a32815e2a0b`.
Las tres unidades tienen preimágenes/postimágenes y hashes en los JSON.
Verificar los bytes y los permisos antes de aplicar cada patch con
`git apply --check`, confirmar en un commit real y registrar los productos
con `register_products.py ROOT PLAN --plan-sha256 SHA_ADJUDICADO`.
El registrador reutiliza `research/register_workspace_products.py` y
atribuye sólo las entradas añadidas a W03 inc-0010. No copiar manifiestos
experimentales. La huella del plan debe proceder de la adjudicación.

- AP01-AP05: 15 rutas, 8 contratos nuevos, 19 regresiones (un fixture
  histórico requiere modo ejecutable; se preserva su fuente). La
  transición AP reemplaza sólo la identidad activa de node-tools.sh.
  No utilizar BLD07-AP-transition.patch de inc-0009.
- BLD04: 5 rutas y 11 contratos nuevos. La interfaz delega en el target
  histórico activo de W01; no requiere otra política de admisión. El
  manifiesto experimental de entradas requiere adjudicación independiente.
- BLD03-BLD05: 5 rutas, 7 contratos nuevos y 10 regresiones. No incorpora
  otros csproj ni parser. La modificación candidata de output_contract.py
  pertenece a W02 y requiere su conciliación. PE-transition agrega la
  autorización de evolución de ese registro previamente ordinario.

La política actual tiene SHA-256
`51e035d3ebece63cb7692f02fd37b055ca169ef118b47cb70a152788f7f65786`.
Las transiciones son propuestas separadas. Para ambas, aplicar AP-transition
antes de PE-transition, comparar contra combined-policy.json y solicitar
nueva adjudicación de la huella. No derivar la autorización de una política
local. Los SHA propuestos sólo fueron utilizados en árboles experimentales.
Ejecutar el verificador con la base de preservación coord-0020 y el SHA
adjudicado independientemente. Los conteos observados no son constantes.

No modificar rutas reservadas sin aceptación de Coordinación. Se conservan
el perfil histórico, los 34 originales privados, ocho lotes, 287 originales,
cuatro PE pendientes, X01 deshabilitada, X02 P0, X03 abierta y F02 abierta
hasta aceptación. No hay SDK, compilación, instalación ni N4/N5 nuevos.
