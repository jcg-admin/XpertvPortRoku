Identidad del encoder: oráculo de argumentos
============================================

En la fuente Bridge coincidente con el baseline contractual, DetectEncoder sondea QSV, NVENC y AMF; LaunchTranscode selecciona h264_qsv, h264_nvenc o libx264. AMF reportado como intento exitoso puede corresponder a -c:v libx264. El Spike propuesto registra argumentos de cada intento, SID y respuesta HTTP; ping informa capacidad detectada y no el encoder efectivo de la sesión. El Spike no fue ejecutado.

Registro: ``encoder-spike-design.json``. Evidencias e identidades: ``evidence.json``.

Estado: awaiting_review; sin nueva ejecución funcional.
