Autonomía de red: admisión y evidencia
======================================

Ejecución local: 362 casos conservados en 11 suites, BSC 0.73.9
sin errores. Las 18 sondas nuevas se reportan aparte: ocho del arranque
con y sin cuenta y diez de propiedad de callbacks. La prueba de
propiedad usa un parser inerte; no otorga credenciales, no escribe
identidad y no adjudica el callback de error. La sonda de arranque
cuenta CheckOtaKit como una frontera, nunca la ejecuta, y despacha
OnIntroTimeout directamente; se esperan dos avisos del emulador.

Se repitieron 21 resultados de selección de variantes y diez de la
guarda de sesión, sin duplicar indicadores. La regresión de variantes
detecta que la configuración AS-IS todavía invoca Bridge en HEVC sin
alternativa y con host presente. No confundir esta observación con el
TO-BE ni retirar el AS-IS.

El arranque exacto de todo el canal sin dobles todavía requiere
aislamiento perimetral antes del sideload y verificación de egreso,
incluido IPv6/DNS y sin rutas alternas. Sirve para arranque degradado,
no para acreditar Portal u OTA, que no se ejecutan aquí. Para el caso
exitoso se preparó el arnés limitado que preserva funciones reales y
sustituye tareas externas. Los cinco criterios físicos siguen NOT_RUN.
