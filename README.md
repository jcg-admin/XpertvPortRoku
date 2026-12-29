# XpertvPortRoku

Port no oficial de XuperTV para Roku. El [aviso de atribución](NOTICE.txt)
distingue el copyright histórico de XuperTV del crédito de la edición
Manguangua. El [aviso del canal](xupertv-app/src/NOTICE.txt) se conserva por
separado para la preparación Roku. Ninguno concede una licencia nueva.

Para trabajar en el corte vigente, consulta [Ingeniería](doc/engineering/index.rst)
y el [flujo de integración local](doc/engineering/bundle-integration.rst).
El canal separa su aplicación (`xupertv-app/src/`) y su biblioteca
(`xupertv-lib/src/`). La preparación local reúne ambas en un solo árbol
Roku, sin descargar ni instalar una biblioteca aparte. Consulta la
[estructura y preparación de fuentes](doc/architecture/roku-task-domains.rst).
Bridge vive en `xupertv-desktop/bridge/`.
[.agents/](.agents/README.md) es la única estructura canónica del repositorio
para roles, instrucciones y flujos de agentes. No se duplica por proveedor.
El distribuible principal es el ZIP propio de Roku. La instalación, el
reemplazo y la reversión se realizan manualmente mediante el
[Development Application Installer oficial](https://developer.roku.com/dev/docs/developer-setup),
con un ZIP verificado y autorización por operación. Bridge es opcional y
no condiciona la autonomía del canal. El Installer Desktop se conserva
como antecedente histórico: no es un entregable ni existe obligación OTA.

Las instrucciones y los resultados históricos que siguen no cualifican el
corte actual ni autorizan generar, instalar o publicar distribuibles.

## Referencia histórica: XuperTV para Roku

> Los cuatro distribuibles originales no son insumos ni criterios de
> aceptación de los productos propios. Su retiro del árbol vigente se
> acredita por separado; permanecen recuperables en el historial Git sin
> volver a incorporar los binarios a la raíz.
> El [procedimiento vigente](doc/engineering/build.rst) sólo prepara entradas
> hasta que se autorice la construcción. La instalación manual también
> requiere autorización por operación.


Port no oficial de **XuperTV** adaptado y optimizado para dispositivos **Roku** (Roku OS). Este proyecto permite ejecutar la interfaz y funcionalidades de XuperTV directamente en televisores y reproductores Roku mediante instalación manual (Sideloading / Modo Desarrollador).

## Características principales
* Interfaz adaptada a la navegación con control remoto Roku.
* Soporte para resoluciones HD y Full HD.
* Optimizado para un rendimiento fluido en dispositivos Roku compatibles.
* Esta versión incluye mejoras en la interfaz y fluidez
* Filtro de peliculas y series con el boton asterisco (*) para filtrar contenido H264 (Rokus viejos) Y H265 (Rokus Nuevos)

## ✅ Dispositivos probados y testeados
Esta versión ha sido probada y verificada con éxito en los siguientes modelos:
* **Roku TV 32" (TCL)**
* **Roku Express 4K**
* **Roku 2**

> **¿Lo probaste en otro modelo?** Si instalaste y testeaste este port en un dispositivo Roku diferente y quieres que lo agregue a la lista de compatibilidad, **escríbeme al privado** con el modelo exacto y tu experiencia.

## Instalación y reemplazo

El canal propio se carga manualmente con un ZIP verificado en el Development
Application Installer de Roku. El [procedimiento vigente](doc/engineering/build.rst)
describe la verificación, el reemplazo y la carga manual de un ZIP anterior.
No requiere el antiguo Installer Desktop ni actualización OTA.

## Nota histórica de la edición original

*Versión Inicial 25-11-2026*
*Edicion Manguangua, ya que esta version es modificada por modders venezolanos*
---

## ⚠️ Aviso Legal y Descargo de Responsabilidad

Este software se proporciona **"tal cual" (as-is)**, únicamente con fines educativos, experimentales y de desarrollo. 

Al descargar, instalar o utilizar esta aplicación, aceptas los siguientes términos:
* **Sin responsabilidad por daños:** El autor y los colaboradores de este proyecto **no se hacen responsables** por cualquier daño directo, indirecto, incidental o consecuente ocasionado a tus dispositivos Roku, televisores, redes o sistemas informáticos derivados de la instalación o el uso de esta aplicación.
* **Uso indebido y malas prácticas:** El desarrollador no respalda, promueve ni se responsabiliza por el mal uso, malas prácticas o cualquier actividad irregular que los usuarios puedan realizar a través de la aplicación.
* **Sin afiliación oficial:** Este es un port independiente creado por la comunidad y no está afiliado, asociado, autorizado ni respaldado de ninguna manera por Roku, Inc. ni por los creadores originales de XuperTV.

**El uso de este software corre estrictamente bajo tu propio riesgo.**
