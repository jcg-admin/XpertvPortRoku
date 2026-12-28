# Evidencia multimedia Windows x64

Sólo ejecuta el compilador de fuentes y el fixture sintético AVC/AAC
sobre loopback. No empaqueta, instala, descarga ni contacta proveedores.
No acredita el nodo Video ni la reproducción en un Roku físico.

Usa una revisión canónica adjudicada y limpia, Node 22.16.0, la
instalación privada brs 0.45.0, BrighterScript 0.73.9 y el par
FFmpeg/ffprobe en un directorio local privado conforme al procedimiento
de aprovisionamiento. No uses un manifiesto generado por ti como prueba
de aprobación: el SHA-256 del manifiesto debe provenir de Dirección.
Si no existe, detén la ejecución. Mantén las rutas privadas sin cambios
durante la ejecución y deshabilita acceso a red externa; deja disponible
loopback. La opción offline declara esa condición, no cambia el firewall.

Desde PowerShell, con rutas absolutas:

```powershell
& $Python -B build/roku/windows/media_executor.py `
  --expected-revision $ExpectedRevision --git $Git --node $Node `
  --brs-entry $BrsJavaScript --bsc-root $BscRoot `
  --media-root $MediaRoot --media-manifest $ApprovedManifest `
  --approved-media-sha256 $ApprovedManifestSha256 `
  --output $NewOutputDirectory --offline-confirmed
$LASTEXITCODE
```

`$BrsJavaScript` es el archivo `node_modules/brs/bin/cli.js` ya
instalado, no el shim de npm. La salida debe ser nueva y estar fuera
del checkout. Entrega `execution.json`, stdout y stderr de cada etapa.
El ejecutor termina con 0 si pasan todas, 1 si falla una etapa y 2
si se bloquea la precondición. El código de cada proceso se conserva;
un timeout o fallo de arranque no se presenta como código de salida.
Se conserva el `stderr` crudo aunque el proceso termine con cero.

Controles portables (no cualificación Windows):

```text
python -B -m unittest discover -s build/roku/windows
```

Si la salida ya existe, el ejecutor no la modifica: selecciona un
directorio nuevo. En una etapa con `INVALID_REPORT`, el campo
`report_problem` distingue codificación inválida (`INVALID_ENCODING`),
JSON inválido (`INVALID_JSON`), campos duplicados (`DUPLICATE_FIELD`)
y un comprobante que no cumple el alcance esperado
(`UNEXPECTED_REPORT`). Consulta el stdout conservado en lugar de
repetir la ejecución en el mismo directorio.
