# XPR-PROJECT-CODE-QUALITY-0001 — Estándar permanente de código

**Proyecto:** XpertvPortRoku  
**Emisor:** XPR-DIR-01 (disposición explícita de Dirección)  
**Responsable de aplicación:** XPR-COORD-01  
**Control:** XPR-PROJECT-CODE-QUALITY-0001  
**Versión:** 1.0.0  
**Vigencia:** inmediata para código nuevo y correcciones autorizadas; sin reescritura de evidencia histórica.

## 1. Instrucciones permanentes del Project

- Use inglés en nombres propios de archivos, directorios, módulos, paquetes, tipos, clases, métodos, firmas, variables, constantes, propiedades, excepciones, pruebas, fixtures, opciones CLI, claves de configuración, claves JSON, encabezados CSV y mensajes técnicos. Use nombres descriptivos, minúsculas con guion bajo (`snake_case`), `CapWords` para clases y `UPPER_CASE` para constantes. Respete los nombres especiales de Python y las convenciones exigidas por lenguajes, frameworks o interfaces preexistentes. No introduzca dígitos en los identificadores propios del código ni en nombres de archivos o directorios de código nuevos. No use nombres genéricos que oculten el propósito, como `test_oracles.py`, `observe`, `data`, `bad` o `utils` cuando no describan una responsabilidad concreta. El vocabulario técnico puede aparecer cuando sea descriptivo; no sustituya indiscriminadamente nombres sin analizar su comportamiento.
- Redacte la documentación metodológica en español de México. Los comentarios y docstrings pueden ir en español. Mantenga el contenido fuente, las traducciones, citas y los valores que representen datos externos en su idioma o formato correspondiente.
- Aplique PEP 8 y PEP 257. Use cuatro espacios, imports agrupados al inicio, nombres significativos, contratos con anotaciones cuando aclaren expectativas y docstrings con propósito y efectos relevantes. Procure líneas de código de hasta 79 caracteres y texto de comentarios/docstrings de hasta 72, salvo excepciones justificadas sin alterar datos ni literales externos. Evite sentencias compuestas en una sola línea. Respete las reglas de Python para nombres especiales, por ejemplo `__init__` y `__name__`.
- Separe entrada, lógica, operaciones de archivo y presentación cuando esa separación facilite la verificación. Adopte Clean Code, SOLID, separación de responsabilidades, DRY, KISS y YAGNI según necesidades demostradas. Favorezca alta cohesión, bajo acoplamiento y contratos comprobables. No cree abstracciones o módulos compartidos prematuros únicamente para eliminar coincidencias textuales.
- Identifique versiones de entradas y dependencias.
- Evalúe un Modular Monolith como candidato conforme se aclaren contratos, cargas, continuidad, concurrencia y límites de responsabilidad. Mantenga decisiones de implementación en revisión hasta disponer de evidencia suficiente.

## 2. Alcance y preservación

La regla de nombres propios nuevos no altera identificadores institucionales, PBI, Task, Assignment, controles, checkpoints, rutas de custodia ni versiones; conserva nombres, firmas, claves y formatos de interfaces existentes, identificadores externos, fixtures y resultados históricos exactos, hashes y valores numéricos del dominio. No cambie código histórico ni contratos sin autorización específica. Los prefijos contractuales de escritura se mantienen exactamente; los archivos de código dentro de ellos respetan el estándar. Los nuevos campos propios de datos y configuración usan nombres descriptivos en inglés; no se renombra el esquema vigente ni se alteran datos externos. No se traducen ni reescriben diagnósticos externos capturados. La evidencia original se conserva con sus hashes; cada mejora tiene su propia identidad y relación de procedencia.

## 3. Control de calidad y entrega

Antes de generar un despacho, Coordinación verifica nombres de productos y contratos; cada Worker revisa sus productos nuevos antes de entrega. Analice AST y nombres de archivo cuando corresponda, convenciones, dígitos en identificadores propios nuevos, propósito de funciones y pruebas, imports, indentación, longitud, docstrings, separación de efectos y pruebas de comportamiento. Documente excepciones necesarias y diferencia entre incumplimiento verificable y revisión semántica de nombres. No use solamente una expresión regular para declarar cumplimiento de Clean Code o SOLID. Registre evidencia de la revisión con localizadores, disposiciones y resultados de controles negativos. No ajuste expectativas para forzar resultados favorables. Si hay desviaciones, corríjalas en un incremento trazable dentro del Ownership; si no es viable, preserve el impedimento específico y continúe tareas independientes. No detenga otros Workers por un incumplimiento localizado.

Las entregas previas se mantienen inmutables; los Workers en ejecución no deben sustituir sus contratos originales. Aplique el control al código nuevo y despachos siguientes; cuando un contrato anterior exige un nombre genérico, registre la incidencia y use una corrección trazable autorizada por Coordinación. No se amplía Ownership ni se autoriza BLD07, adquisición X02, ejecución nativa o promoción por este estándar.

## Referencias oficiales

- PEP 8: https://peps.python.org/pep-0008/
- PEP 257: https://peps.python.org/pep-0257/

Las restricciones adicionales de dígitos y nombres genéricos son disposiciones del Project, no prohibiciones universales de las PEP.
