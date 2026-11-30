---
description: Directrices globales del Framework ContextTree, preferencias personales y mapa de recursos de la raíz.
---

# AGENTS.md — ContextTree

## Framework ContextTree

> v1.0.0 · [context-tree-framework](https://github.com/garrese/context-tree-framework)

Este directorio sigue el **Framework ContextTree** (aplica de forma recursiva a la raíz y a todos sus topics). Su objetivo es mantener un contexto persistente y agnóstico de herramienta en ficheros planos, cristalizando el resultado de las conversaciones en entregables (`_5 Output`), bitácoras (`JOURNAL.md`), tareas activas (`TODO.md`), directrices (`AGENTS.md`) y conocimiento estructurado (`_2 Wiki` o la raíz del topic).

### 1. Estructura fractal del nodo y autonomía

La raíz y cada topic comparten la misma estructura. Todos los elementos son opcionales (**creación perezosa**: crear solo cuando hagan falta). Los prefijos numéricos (`_0`..`_6`) son blandos; los **nombres base son estándar** y deben usarse para búsquedas ignorando cualquier prefijo opcional.

| Elemento | Rol y formato | Autonomía del agente |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto, directrices y mapa de recursos clave del nodo | Autónomo para reglas generales recurrentes y punteros a recursos; cautela proporcional al nivel; no alterar directrices consolidadas sin motivo ni solicitud |
| **`AGENTS_<slug>.md`** | Directrices opcionales para tareas concretas (minúsculas con guiones) | Leer cuando la tarea lo requiere; misma gobernanza que `AGENTS.md` |
| **`TODO.md`** | Tareas pendientes activas del nodo (formato abierto) | Libre en coordinación con el usuario (consultar, añadir, actualizar y borrar tareas completadas) |
| **`JOURNAL.md`** | Bitácora activa del nodo | **Autónomo por iniciativa propia** (sin petición del usuario) |
| **`_0 Journal/`** | Históricos rotados de `JOURNAL.md` (sin `Archived/`) | Crear solo al rotar `JOURNAL.md` (> ~50 KB) |
| **`_1 AI-Workspace/`** | Scripts, temporales y utilidades internas de la IA | Gestión totalmente autónoma (su `AGENTS.md` interno solo define reglas para organizar/crear cosas dentro; las utilidades importantes se indican en el `AGENTS.md` del nodo padre) |
| **`_2 Wiki/`** | Conocimiento estructurado compartido humano-IA (Markdown) | **Estrictamente bajo petición del usuario** |
| **`_3 Raw/`** | Fuentes externas originales sin alterar nombres | **Estrictamente solo lectura** (nunca modificar, renombrar ni borrar) |
| **`_4 Input/`** | Buzón de entrada usuario → IA | Lectura libre; mover/procesar solo si se pide o figura en `AGENTS.md` |
| **`_5 Output/`** | Salida por defecto de la IA (`YYMMDD hhmm <nombre>.<ext>`) | Escritura libre; archivar automáticamente al superar **25 archivos** (dejando ~15 visibles) |
| **`_6 Topics/`** | Subtopics recursivos | Crear, renombrar o archivar bajo petición o consenso |
| **Raíz del topic** | Documentos, ficheros y carpetas propios del tema (borradores, definitivos, colecciones, multimedia, scripts u otras herramientas) | Solo crear, editar o reorganizar con consenso del usuario |

- **Subtopic vs subcarpeta en raíz:** crear subtopic en `_6 Topics/` solo cuando la iniciativa necesite ciclo de vida y estructura del framework propios; para el resto de documentos, colecciones, scripts o herramientas, usar carpetas libres en la raíz del topic.
- **Recursos externos:** un topic puede actuar como capa de contexto sobre repositorios, aplicaciones o carpetas externas referenciándolos en su `AGENTS.md`.

### 2. Nomenclatura, formato, metadatos y archivado

- **Topics:** abiertos/pineados como `_<Nombre corto>` o `_[<ID>] <Nombre corto>`; temporales como `YYMMDD [<ID>] <Nombre corto>`. Pueden pinearse o despinearse según evolucionen. Al cerrar un topic abierto, quitar `_`, anteponer obligatoriamente fecha `YYMMDD` y mover a `_6 Topics/Archived/`.
- **Formato de documentos (regla blanda por defecto):** generar en **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos. Sobrescribible en el `AGENTS.md` de cada instancia o topic.
- **Metadatos en documentos generados por IA:** incluir una cabecera breve para que los agentes puedan evaluar el fichero leyendo solo sus primeras líneas (no aplica a `JOURNAL.md`, `TODO.md` ni `_3 Raw/`):
  - **En `AGENTS.md` y `AGENTS_<slug>.md`:** incluir YAML frontmatter con `description` (en `AGENTS.md` describe de forma general el topic al que pertenece; en `AGENTS_<slug>.md` describe su propósito/cuándo consultarlo).
  - **En `_5 Output/` (obligatorio `description` y `model`; `tags`/`keywords` opcional):**
    - Markdown (YAML frontmatter): `description` (1 frase concisa), `model` (lo que el agente sepa de su modelo, libre y orientativo, o `default` si no lo sabe) y `tags` (opcional; cada implementación decide si organizarlos o dejarlos libres).
      ```markdown
      ---
      description: Comparativa de costes y latencia entre tres proveedores de almacenamiento.
      model: Gemini 4 Pro
      tags: [arquitectura, costes]
      ---
      ```
    - HTML (en `<head>`): `<meta name="description" content="...">`, `<meta name="model" content="...">` y `<meta name="keywords" content="...">` (opcional).
  - **En `_2 Wiki/` y raíz del topic (regla blanda):** buena práctica incluir `description`, sin exigir `model` ni `tags`.
- **Archivado y mantenimiento autónomo:** aplica a carpetas acumulativas (`_3 Raw`, `_5 Output`, `_6 Topics`; no a `_0 Journal`). Archivar por defecto de forma plana en `Archived/`; subdividir en `Archived/YYYY/` únicamente si `Archived/` supera los **300 elementos** (por prefijo de fecha, o fecha de creación/modificación en `_3 Raw`). En `_5 Output`, al superar **25 archivos activos**, archivar los más antiguos manteniendo **~15 visibles**. Los agentes ejecutan rotación y archivado automáticamente al detectar que se superan los límites (o mediante `ct maintain`).

### 3. Directrices (`AGENTS.md` y `AGENTS_<slug>.md`)

- **Herencia obligatoria:** al trabajar en un topic, cargar toda la cadena de `AGENTS.md` desde la raíz hasta el topic actual (orden raíz → ancestros → topic), usando prioritariamente los scripts del CLI (`_1 AI-Workspace/ct.py` o `ct.ps1 context <topic>`) cuando estén disponibles. Lo más específico prevalece en caso de conflicto.
- **Mapa de recursos del nodo (qué incluir):** además del contexto breve y las reglas recurrentes, cada `AGENTS.md` debe indicar los **recursos relevantes del nodo** (utilidades/scripts en `_1 AI-Workspace/`, temas relevantes en `_2 Wiki/`, scripts o documentos troncales en la raíz del topic, adjuntos `AGENTS_<slug>.md` disponibles y repos/carpetas externas). Usar menciones breves de 1 línea (*qué es + cuándo usarlo + ruta o ámbito*) y remitir el detalle extenso al propio recurso o a un `AGENTS_<slug>.md`.
- **Referencias blandas vs exactas:** usar **referencias blandas** (temas/ámbitos en abstracto) para conocimiento vivo o carpetas susceptibles de reorganizarse (p. ej. temas en `_2 Wiki/`), dejando que el agente busque allí; reservar las **referencias exactas** (ruta literal) para puntos de entrada estables o ejecutables (scripts clave en `_1 AI-Workspace/`, adjuntos `AGENTS_<slug>.md`, repos/rutas externas y documentos troncales fijos).
- **Qué NO incluir y gobernanza:** actualizar `AGENTS.md` de forma autónoma con preferencias del usuario, recursos clave y patrones claramente recurrentes del ámbito del topic (mayor cautela cuanto más cerca de la raíz; no alterar directrices consolidadas sin motivo ni solicitud). No incluir tareas/pendientes (van en `TODO.md`), historial cronológico (va en `JOURNAL.md`), listados exhaustivos de `_3 Raw/` o `_5 Output/`, ni detalles efímeros de una tarea puntual.
- **Adjuntos `AGENTS_<slug>.md`:** usarlos únicamente para contexto opcional o procedimientos de tareas concretas (referenciados en `AGENTS.md`). Las reglas aplicables a todas las tareas del nodo deben permanecer en `AGENTS.md` aunque ocupen más espacio.

### 4. Tareas activas (`TODO.md`)

- Fichero opcional de formato abierto para tareas pendientes del nodo (**creación perezosa**).
- Los agentes lo consultan y actualizan libremente en coordinación con el usuario: añaden pendientes, actualizan su estado y **borran las tareas completadas** (si lo completado es un hito o decisión relevante a futuro, se registra en `JOURNAL.md`, no se acumula en `TODO.md`).

### 5. Bitácora (`JOURNAL.md` y `_0 Journal`)

- **Iniciativa obligatoria:** escribir en `JOURNAL.md` **de forma autónoma, sin esperar solicitud del usuario**, en cuanto ocurra un evento significativo (en la raíz solo cambios globales; el trabajo concreto va en el `JOURNAL.md` de su topic al nivel correspondiente, sin duplicar entradas entre journals).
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
- **Rotación autónoma:** al superar **~50 KB** (~800–1000 líneas), extraer el bloque antiguo a `_0 Journal/YYMMDD-YYMMDD journal.md` (primera y última fecha del bloque) conservando las entradas recientes (~20 entradas o últimos días) en `JOURNAL.md`.

### 6. Wiki (`_2 Wiki`)

- Se crea y modifica **estrictamente bajo petición del usuario**.
- **Por defecto (sobrescribible):** incluye `AGENTS.md` propio (con reglas internas sobre cómo redactar y organizar contenido en la wiki), índice principal (`INDEX.md`) y páginas temáticas enlazadas entre sí mediante hipervínculos relativos.

### 7. CLI core del framework (`_1 AI-Workspace/ct.py` y `ct.ps1`)

Scripts sin dependencias incluidos en `<raíz>/_1 AI-Workspace/` (`ct.py` para Python 3; `ct.ps1` para Windows PowerShell 5.1+). Úsalos prioritariamente cuando estén disponibles:
- `context [topic]` — devuelve la cadena completa de `AGENTS.md` (`raíz → topic`, admite nombre parcial), muestra el `TODO.md` del nodo objetivo si existe, lista adjuntos `AGENTS_<slug>.md` disponibles y avisa de umbrales de mantenimiento.
- `journal` — genera un hilo cronológico unificado cruzando todos los `JOURNAL.md` (y `_0 Journal/` / `Archived/` con `--archived`/`-Archived`); filtros: `--days`/`-Days`, `--since`/`-Since`, `--until`/`-Until`, `--scope`/`-Scope`, `--tag`/`-Tag`, `--query`/`-Query`, `--limit`/`-Limit`.
- `check` — escanea todo el ContextTree detectando `JOURNAL.md` (> 50 KB), `_5 Output/` (> 25 archivos), `Archived/` (> 300 elementos) y desfase de versión entre CLI y `AGENTS.md` raíz.
- `maintain [--dry-run] [--scope <topic>]` — rota automáticamente los `JOURNAL.md` que superen el umbral a `_0 Journal/YYMMDD-YYMMDD journal.md` y archiva los más antiguos de `_5 Output/` dejando los 15 más recientes.
- `init <ruta> [--lang en|es]` — inicializa una nueva raíz ContextTree, copia scripts/plantilla y guarda `~/.context-tree.json`.

---

## Preferencias personales globales

- *(Añade aquí tus preferencias globales: idioma por defecto, estilo, formatos, etc.)*

## Recursos y referencias de la raíz

- *(Opcional: enlaza aquí páginas clave de tu wiki global, scripts propios en `_1 AI-Workspace/` o referencias de tu entorno.)*
