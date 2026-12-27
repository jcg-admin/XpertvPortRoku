---
name: bridge-session-verification
description: Verificar propiedad SID y época de sesión Bridge (D02/R02) ante STOP, reemplazo de sesión y respuesta tardía mediante replays de fuente productiva.
---

# Propiedad de sesión Bridge

- Separa identidad SID de época y dueño. Reutiliza el mismo SID para
  el sucesor en el caso adverso: usar otro SID no detecta la pérdida
  de la comparación de época.
- Distingue admisión, emisión de cabecera, emisión del cuerpo y
  limpieza tardía. El evento anterior no debe publicar para el
  sucesor ni retirarlo. Conserva un caso positivo que demuestre que
  el dueño vigente sigue enviando los datos.
- No extrapoles un doble de flujo a cancelación del socket ni a
  recuperación Roku física; no ejecutes Bridge ni modifiques su
  control operativo para correr estos replays.

Desde la raíz, con el SDK .NET 8.0.428 fijado, `SDK` apuntando a su
raíz y rutas de salida nuevas:

```sh
python3 -B tests/desktop/d02_reused_sid/replay.py "$SDK" "$SID_OUTPUT"
python3 -B tests/desktop/d02_late_segment/replay.py "$SDK" "$LATE_OUTPUT"
```

Los replays compilan fragmentos C# 5 de fuente activa y usan dobles
de E/S. Estas pruebas no acreditan Windows/net48, NTFS ni asociación
con playback en Roku. Para asociar Roku y Bridge, verifica la cadena
de identidad y evento en ambos lados de la misma ejecución autorizada.
