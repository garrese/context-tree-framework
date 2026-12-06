---
description: Directrices globales del Framework ContextTree y preferencias personales.
---

# Framework ContextTree

> v1.1.0 · [context-tree-framework](https://github.com/garrese/context-tree-framework)

Este directorio sigue el **Framework ContextTree** (aplica de forma recursiva a la raíz y a todos sus topics). Su objetivo es mantener un contexto persistente y agnóstico de herramienta en ficheros planos, cristalizando el resultado de las conversaciones en entregables (`_Output`), bitácoras (`JOURNAL.md`), tareas activas (`TODO.md`), directrices (`AGENTS.md`) y conocimiento estructurado (`__Wiki` o la raíz del topic).

## 1. Estructura fractal del nodo y autonomía

La raíz y cada topic comparten la misma estructura. Todos los elementos son opcionales (**creación perezosa**: crear solo cuando hagan falta). Los prefijos (`__` para carpetas auxiliares arriba, `_` para el flujo principal abajo) son blandos; los **nombres base son estándar** y deben usarse para búsquedas ignorando cualquier prefijo opcional (incluidos prefijos numéricos heredados).

**Niveles de autonomía** (sobrescribibles globalmente en el `AGENTS.md` raíz o localmente en cada topic):
- **`explicit`**: crear, editar o borrar únicamente ante orden explícita o confirmación previa del usuario.
- **`coordinated`**: aplicar cambios cuando estén claramente acordados o implícitos en la conversación sin pedir permiso formal, **avisando siempre al usuario** de lo modificado.
- **`free`**: autonomía total para crear, actualizar, organizar, rotar y limpiar por iniciativa propia.

| Elemento | Rol y formato | Autonomía por defecto |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto y directrices recurrentes del nodo | zona `explicit` + zona `free` |
| **`AGENTS_<slug>.md`** | Directrices opcionales para tareas concretas (minúsculas con guiones; lectura bajo demanda) | zona `explicit` + zona `free` |
| **`TODO.md`** | Tareas pendientes activas del nodo (formato abierto) | `coordinated` |
| **`JOURNAL.md`** | Bitácora activa del nodo (rota en `__Journal/` > ~50 KB) | `free` |
| **`__AI-Workspace/`** | Scripts, temporales y utilidades internas de la IA | `free` |
| **`__Wiki/`** | Conocimiento estructurado compartido humano-IA (Markdown) | `coordinated` |
| **`_Input/`** | Material de entrada y fuentes externas originales aportadas por el usuario; incluye `_INDEX.md` con breve descripción del contenido | `explicit` (`_INDEX.md`: `free`) |
| **`_Output/`** | Salida por defecto de la IA (`YYMMDD hhmm <nombre>.<ext>`); archiva automáticamente > **25 archivos** (dejando ~15 visibles) | `coordinated` |
| **`_Topics/`** | Subtopics recursivos | `coordinated` |
| **Raíz del topic** | Documentos, ficheros y carpetas propios del tema (borradores, definitivos, colecciones, multimedia, scripts u otras herramientas) | `coordinated` |

- **`_Input/_INDEX.md` (`free` proactivo):** dado que los ficheros originales de `_Input/` no llevan cabeceras de metadatos, los agentes crean y mantienen proactivamente `_Input/_INDEX.md` con una breve descripción de sus documentos y estructura (sin modificar ni renombrar los ficheros originales ni archivar `_INDEX.md`).
- **Subtopic vs subcarpeta en raíz:** crear subtopic en `_Topics/` solo cuando la iniciativa necesite ciclo de vida y estructura del framework propios; para el resto de documentos, colecciones, scripts o herramientas, usar carpetas libres en la raíz del topic.
- **Recursos externos:** un topic puede actuar como capa de contexto sobre repositorios, aplicaciones o carpetas externas referenciándolos en su `AGENTS.md`.

## 2. Nomenclatura, formato, metadatos y archivado

- **Topics:** abiertos/pineados como `_<Nombre corto>` o `_[<ID>] <Nombre corto>`; temporales como `YYMMDD [<ID>] <Nombre corto>`. Pueden pinearse o despinearse según evolucionen. Al cerrar un topic abierto, quitar `_`, anteponer obligatoriamente fecha `YYMMDD` y mover a `_Topics/Archived/`.
- **Formato de documentos (regla blanda por defecto):** generar en **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos. Sobrescribible en el `AGENTS.md` de cada instancia o topic.
- **Metadatos en documentos generados por IA:** incluir una cabecera breve para que los agentes puedan evaluar el fichero leyendo solo sus primeras líneas (no aplica a `JOURNAL.md`, `TODO.md` ni a los ficheros externos de `_Input/`, que se describen en `_Input/_INDEX.md`):
  - **En `AGENTS.md` y `AGENTS_<slug>.md`:** incluir YAML frontmatter con `description`. En `AGENTS.md`, describir en 1 frase concreta **de qué trata el topic y su alcance real**, evitando muletillas meta redundantes (*«directrices, contexto o reglas del topic»*); en `AGENTS_<slug>.md`, indicar para qué tarea concreta sirve y cuándo consultarlo.
  - **En `_Output/` (obligatorio `description` y `model`; `tags`/`keywords` opcional):**
    - Markdown (YAML frontmatter): `description` (1 frase concisa), `model` (lo que el agente sepa de su modelo, libre y orientativo, o `default` si no lo sabe) y `tags` (opcional; cada implementación decide si organizarlos o dejarlos libres).
      ```markdown
      ---
      description: Comparativa de costes y latencia entre tres proveedores de almacenamiento.
      model: Gemini 4 Pro
      tags: [arquitectura, costes]
      ---
      ```
    - HTML (en `<head>`): `<meta name="description" content="...">`, `<meta name="model" content="...">` y `<meta name="keywords" content="...">` (opcional).
  - **En `__Wiki/` y raíz del topic (regla blanda):** buena práctica incluir `description`, sin exigir `model` ni `tags`.
- **Archivado y mantenimiento autónomo:** aplica a carpetas acumulativas (`_Input`, `_Output`, `_Topics`; no a `__Journal`). Archivar por defecto de forma plana en `Archived/`; subdividir en `Archived/YYYY/` únicamente si `Archived/` supera los **300 elementos** (por prefijo de fecha, o fecha de creación/modificación en `_Input`). En `_Output`, al superar **25 archivos activos**, archivar los más antiguos manteniendo **~15 visibles**. Los agentes ejecutan rotación y archivado automáticamente al detectar que se superan los límites (o mediante `ct maintain`).

## 3. Directrices (`AGENTS.md` y `AGENTS_<slug>.md`)

- **Herencia obligatoria:** al trabajar en un topic, cargar toda la cadena de `AGENTS.md` desde la raíz hasta el topic actual (orden raíz → ancestros → topic), usando prioritariamente los scripts del CLI (`__AI-Workspace/ct.py` o `ct.ps1 context <topic>`) cuando estén disponibles. Lo más específico prevalece en caso de conflicto.
- **Estructura en dos zonas y precedencia:** al crear `AGENTS.md` o `AGENTS_<slug>.md`, delimitar por defecto dos secciones H1:
  - **`# Contexto curado` (`explicit`)**: reglas finas, decisiones firmes, preferencias estables o contexto que el usuario quiere proteger; solo se modifica ante orden explícita o confirmación previa.
  - **`# Contexto de trabajo` (`free`)**: contexto operativo, vivo o de menor supervisión que los agentes construyen y mantienen de forma autónoma (incluye también contexto aportado por el usuario que no requiera protección estricta).
  - En el `AGENTS.md` raíz, el bloque `# Framework ContextTree` se considera de solo lectura para los agentes (pensado para sustituirse íntegro al actualizar de versión); cualquier preferencia o sobrescritura personal va en `# Contexto curado`. Si se personalizan los niveles de autonomía del fichero, el usuario elige sus propias cabeceras. En caso de conflicto entre zonas, prevalece siempre la zona más estricta (`# Contexto curado`).
- **Iniciativa proactiva y límites de alcance:** construir, refinar y podar proactivamente en `# Contexto de trabajo` (sin esperar petición) cualquier contexto duradero que ahorre repetir explicaciones en futuras sesiones —por ejemplo, sobre el **usuario** (perfil, rol, forma de trabajar), la **organización, negocio o dominio** del topic, el **entorno técnico y herramientas**, o **convenciones, preferencias y trampas conocidas**— sin limitarse a estos ámbitos. Mantenerlo conciso y eliminar lo obsoleto. **No incluir** tareas activas (`TODO.md`), historial cronológico (`JOURNAL.md`) ni inventarios exhaustivos de `_Input/`, `_Output/` o `_Topics/`.
- **Referencias a recursos (blandas vs. exactas) y `AGENTS.md` de subcarpetas:** referenciar en `AGENTS.md` solo recursos clave que el agente necesite conocer de entrada (utilidades en `__AI-Workspace/`, ámbitos de `__Wiki/`, documentos troncales, adjuntos `AGENTS_<slug>.md`, repos/rutas externas), **excluyendo subtopics de `_Topics/`** (descubribles por nombre, `description` o `ct topics`, salvo dependencias transversales reales). Usar **referencias blandas** (ámbitos/temas en abstracto) para conocimiento vivo o carpetas susceptibles de reorganizarse (p. ej. `__Wiki/`) y **referencias exactas** (ruta literal) para puntos de entrada estables o ejecutables. Cualquier subcarpeta interna (`__Wiki/`, `__AI-Workspace/` o subcarpetas propias de la raíz) puede tener su propio `AGENTS.md` únicamente para reglas sobre **cómo organizar o trabajar dentro**; *qué contiene y cuándo acudir* va en el `AGENTS.md` del nodo padre (ya que el interno solo se lee al entrar).
- **Adjuntos `AGENTS_<slug>.md`:** usarlos únicamente para contexto opcional o procedimientos de tareas concretas (referenciados en `AGENTS.md`). Las reglas aplicables a todas las tareas del nodo deben permanecer en `AGENTS.md` aunque ocupen más espacio.

## 4. Tareas activas (`TODO.md`)

- Fichero opcional de formato abierto para tareas pendientes del nodo (**creación perezosa**).
- Autonomía por defecto `coordinated`: añadir pendientes, actualizar estado y **borrar las tareas completadas** cuando esté claramente acordado o implícito, avisando siempre al usuario (si lo completado es un hito o decisión relevante a futuro, registrarlo en `JOURNAL.md`, no acumularlo en `TODO.md`).

## 5. Bitácora (`JOURNAL.md` y `__Journal`)

- **Iniciativa obligatoria (`free`):** escribir en `JOURNAL.md` **de forma autónoma, sin esperar solicitud del usuario**, en cuanto ocurra un evento significativo (en la raíz solo cambios globales; el trabajo concreto va en el `JOURNAL.md` de su topic al nivel correspondiente, sin duplicar entradas entre journals).
- **Formato compacto** (orden *append* al final; tags opcionales; rutas relativas inline):
  ```markdown
  # YYYY-MM-DD
  HHMM - #tag - Texto conciso del evento (`ruta/referencia.md`).
  HHMM - Texto conciso sin tags.
  ```
- **Criterio de escritura** (*¿importará recordar esto dentro de una semana o un mes?*):
  - **SÍ:** hitos/entregables relevantes o cambios de fase; cambios estructurales o de alcance (crear/archivar subtopics, nuevos requisitos de fondo); decisiones de impacto duradero; bloqueos reales o cambios de rumbo y su resolución definitiva.
  - **NO:** errores menores resueltos en depuración rutinaria, consultas exploratorias sin conclusión duradera, retoques menores o borradores descartados.
  - **Inmediatez sin ruido:** anotar al materializarse el evento (no esperar a un cierre de sesión). Si el mismo día sigue el trabajo sobre el mismo evento/entregable, actualizar o complementar la entrada en vez de crear micro-entradas paso a paso.
- **Rotación autónoma:** al superar **~50 KB** (~800–1000 líneas), extraer el bloque antiguo a `__Journal/YYMMDD-YYMMDD journal.md` (primera y última fecha del bloque) conservando las entradas recientes (~20 entradas o últimos días) en `JOURNAL.md`.

## 6. Wiki (`__Wiki`)

- Autonomía por defecto `coordinated` (crear o actualizar cuando esté claramente acordado o solicitado, avisando siempre al usuario).
- **Por defecto (sobrescribible):** incluye `AGENTS.md` propio (con reglas internas sobre cómo redactar y organizar contenido en la wiki), página principal (`_HOME.md`) y páginas temáticas enlazadas entre sí mediante hipervínculos relativos.

## 7. CLI core del framework (`__AI-Workspace/ct.py` y `ct.ps1`)

Scripts sin dependencias incluidos en `<raíz>/__AI-Workspace/` (`ct.py` para Python 3; `ct.ps1` para Windows PowerShell 5.1+). Úsalos prioritariamente cuando estén disponibles:
- `context [topic]` — devuelve la cadena completa de `AGENTS.md` (`raíz → topic`, admite nombre parcial), muestra el `TODO.md` del nodo objetivo si existe, lista adjuntos `AGENTS_<slug>.md` disponibles y avisa de umbrales de mantenimiento.
- `topics [topic] [--recursive/-Recursive] [--archived/-Archived]` — lista los subtopics de la raíz o de un topic junto con la `description` de su `AGENTS.md` (opcionalmente de forma recursiva y/o incluyendo archivados).
- `journal` — genera un hilo cronológico unificado cruzando todos los `JOURNAL.md` (y `__Journal/` / `Archived/` con `--archived`/`-Archived`); filtros: `--days`/`-Days`, `--since`/`-Since`, `--until`/`-Until`, `--scope`/`-Scope`, `--tag`/`-Tag`, `--query`/`-Query`, `--limit`/`-Limit`.
- `check` — escanea todo el ContextTree detectando `JOURNAL.md` (> 50 KB), `_Output/` (> 25 archivos), `Archived/` (> 300 elementos) y desfase de versión entre CLI y `AGENTS.md` raíz.
- `maintain [--dry-run] [--scope <topic>]` — rota automáticamente los `JOURNAL.md` que superen el umbral a `__Journal/YYMMDD-YYMMDD journal.md` y archiva los más antiguos de `_Output/` dejando los 15 más recientes.
- `init <ruta> [--lang en|es]` — inicializa una nueva raíz ContextTree, copia scripts/plantilla y guarda `~/.context-tree.json`.

# Contexto curado

# Contexto de trabajo
