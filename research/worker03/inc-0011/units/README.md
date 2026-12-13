# Integración independiente AP01–AP05

Referencia exacta: 0223bb885b12078b1bc9ca9277374be141f4a7d0.
Verificar preimágenes y SHA-256 del patch con AP01-AP05.json. Aplicar
AP01-AP05.patch en un clon privado, comprobar postimágenes y confirmar
con las identidades Git exigidas. No aplicar las transiciones anteriores.
AP-transition.patch es separado y requiere adjudicación independiente
sobre la política vigente; AP-transition-evidence.json documenta las
tres operaciones (dos identidades activas actualizadas y una evolución
específica nueva), sin cambios en los registros históricos. Confirmar
el commit de política y registrar productos con register_products.py
usando el plan y el digest adjudicados. No copiar el manifiesto de un
clon experimental. Verificar BLD07 con el nuevo digest externo.

La restauración privada autorizada no activa el árbol compartido.
Recuperar ambos archivos de originales y el recibo exacto desde Library,
usar evidence/receive_npm_originals.py en destino nuevo y luego
build/toolchain/private_node_restore.py por lote, como documenta
operational-profiles.rst del candidato. No transferir node_modules ni
inventar aprobaciones. Las propuestas por lote en evidence/ necesitan
adjudicación externa de custodia, licencia, host y activación; los paths
son del host observado, no rutas universales. brs conserva RED funcional
acotado; bsc validó sin despliegue. Los avisos y la auditoría de seguridad
pendientes no se dan por resueltos. X02 sigue P0; PE y N5 pendientes.
