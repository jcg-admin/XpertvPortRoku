# Señales opt-in para un futuro LAB C06

Estas señales no forman parte del ZIP 0005 ni del LAB histórico 2.0.154.
El verificador reconstruye las fuentes a partir de Git, aplica los cambios
posteriores verificados y añade los dos observadores sólo en un staging
temporal. No empaqueta ni instala.

```sh
python -B tests/roku/native/lab_signals/verify.py /ruta/brs /ruta/bsc
python -B -m unittest discover -s tests/roku/native
```

- [Video](https://developer.roku.com/dev/docs/video): sólo se comparan
  posiciones de muestras renderizadas de la misma época y clip, de forma
  independiente para audio y video. Se emiten booleanos opcionales, no
  identificadores ni relojes crudos. Un campo ausente, un salto hacia atrás
  o una frontera de intento no es un bloqueo audiovisual acreditado. Dos
  señales positivas tampoco sustituyen la observación de imagen y audio.
  No se habilita `asyncStopSemantics`.
- [Puntos de entrada Roku](https://developer.roku.com/dev/docs/dev-environment):
  sólo se conservan categorías permitidas del lanzamiento y de la salida
  anterior. El primer relanzamiento es el que puede conservar ese motivo.
  Navegación cubre Home y Back; un motivo desconocido no demuestra una
  salida limpia. No se infiere reinstalación ni visibilidad del mosaico.

Alcance: C06, `XPR-REQ-TOBE-ROKU-AUTONOMY`, evidencia de ingeniería
offline. Las pruebas nativas de continuidad y Home quedan abiertas.
