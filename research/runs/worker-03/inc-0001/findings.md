# Hallazgos y frontera

- Q01 (CC34): bloqueado. Inventario efectivo y recetas de custodia en
  provisioning.md; falta un medio autorizado con dependencias originales.
- Q02 (CC34): RED: recover.sh exigía origin, que no existe en el clon
  independiente. GREEN: dos clones locales recuperan el SHA exacto, con
  HEAD separado y árbol limpio. Pruebas de entradas inválidas. La fase
  ZIP histórica se caracterizó ejecutando únicamente las funciones AST
  revisadas de stage y packages.build, sin lector PE ni bsc. Dos perfiles
  producen 76 entradas y la misma huella histórica. Se compararon los
  cinco artefactos por perfil: tres identidades ZIP coinciden y dos PE
  están bloqueados. Tres metadatos históricos por perfil coinciden con
  sus huellas almacenadas (no son regeneraciones). Python 3.13.5 no
  reemplaza el 3.12 bloqueado. No se acredita N4 nuevo para todo el perfil.
- Q03 (CC08, CC19, CC34): XML (15 componentes), estructura (43 rutas),
  recursos (4 referencias, mapa y decodificación MP3), workspace (9
  actividades, 159 registros) y 11 pruebas de workspace pasan. Aislamiento
  completo bloqueado por dnfile y .NET. No se califica N5 integral.
- Coordinación: recibir el delta, conciliar documentación y controles
  compartidos; actualizar índices y checksums agregados fuera del ownership.
- Siguiente comprobación: recibir y verificar insumos autorizados,
  ejecutar ambos perfiles completos y comparar las ocho huellas por
  perfil, ejecutar contratos negativos e aislamiento; después realizar
  regresiones con brs/bsc en las conversaciones correspondientes.
