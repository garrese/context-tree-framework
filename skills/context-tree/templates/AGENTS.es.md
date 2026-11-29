# AGENTS.md — ContextTree

> **Advertencia de carga global:** Este archivo se carga al inicio de todas las sesiones dentro de ContextTree. Mantenlo claro, accionable y sin ruido ni detalles de tareas puntuales.

---

## Preferencias globales

- *(Añade aquí tus preferencias globales: idioma por defecto, estilo, punteros clave del entorno, etc.)*

---

## Framework ContextTree (v1)

> Este directorio sigue el **Framework ContextTree**. Estas reglas se cargan en todas las sesiones y aplican de forma recursiva a la raíz y a todos sus topics.

### 1. Estructura fractal del nodo y autonomía

La raíz y cada topic comparten la misma estructura. Todos los elementos son opcionales (**creación perezosa**: crear solo cuando hagan falta). Los prefijos numéricos (`_00`..`_07`) son blandos; los **nombres base en inglés son estándar** y deben usarse para búsquedas ignorando cualquier prefijo opcional.

| Elemento | Rol y formato | Autonomía del agente |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto, directrices y utilidades clave del nodo | Autónomo para reglas generales recurrentes; cautela proporcional al nivel; no alterar directrices consolidadas sin motivo ni solicitud |
| **`AGENTS_<slug>.md`** | Directrices opcionales para tareas concretas (minúsculas con guiones) | Leer cuando la tarea lo requiere; misma gobernanza que `AGENTS.md` |
| **`JOURNAL.md`** | Bitácora activa del nodo | **Autónomo por iniciativa propia** (sin petición del usuario) |
| **`_00 AI-Workspace/`** | Scripts, temporales y utilidades internas de la IA | Gestión totalmente autónoma (su `AGENTS.md` interno solo define reglas para organizar/crear cosas dentro; las utilidades importantes se indican en el `AGENTS.md` del nodo padre) |
| **`_01 Apps/`** | Aplicaciones terminadas (`<nombre-con-guiones>/`) | Bajo petición del usuario (en desarrollo viven en un topic) |
| **`_02 Wiki/`** | Conocimiento estructurado compartido humano-IA (Markdown) | **Estrictamente bajo petición del usuario** |
| **`_03 Journal/`** | Históricos rotados de `JOURNAL.md` (sin `Archived/`) | Crear solo al rotar `JOURNAL.md` (> ~50 KB) |
| **`_04 Raw/`** | Fuentes externas originales sin alterar nombres | **Estrictamente solo lectura** (nunca modificar, renombrar ni borrar) |
| **`_05 Input/`** | Buzón de entrada usuario → IA | Lectura libre; mover/procesar solo si se pide o figura en `AGENTS.md` |
| **`_06 Output/`** | Salida por defecto de la IA (`YYYYMMDD hhmm <nombre>.<ext>`) | Escritura libre; archivar automáticamente al superar **50 archivos** |
| **`_07 Topics/`** | Subtopics recursivos | Crear, renombrar o archivar bajo petición o consenso |
| **Raíz del topic** | Documentos finales y subcarpetas propios del tema | Solo crear, editar o reorganizar con consenso del usuario |

- **Subtopic vs subcarpeta en raíz:** crear subtopic en `_07 Topics/` solo cuando la iniciativa necesite ciclo de vida y estructura del framework propios; para colecciones simples de archivos, usar subcarpetas libres en la raíz del topic.
- **Recursos externos:** un topic puede actuar como capa de contexto sobre repositorios o carpetas externas referenciándolos en su `AGENTS.md`.

### 2. Nomenclatura, formato y archivado

- **Topics:** abiertos/pineados como `_<Nombre corto>` o `_[<ID>] <Nombre corto>`; temporales como `YYYYMMDD [<ID>] <Nombre corto>`. Pueden pinearse o despinearse según evolucionen. Al cerrar un topic abierto, quitar `_`, anteponer obligatoriamente fecha `YYYYMMDD` y mover a `_07 Topics/Archived/`.
- **Formato de documentos (regla blanda por defecto):** generar en **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos. Sobrescribible en el `AGENTS.md` de cada instancia o topic.
- **Archivado y mantenimiento autónomo:** aplica a carpetas acumulativas (`_04 Raw`, `_06 Output`, `_07 Topics`; no a `_03 Journal`). Archivar por defecto de forma plana en `Archived/`; subdividir en `Archived/YYYY/` únicamente si `Archived/` supera los **300 elementos** (por prefijo `YYYYMMDD`, o fecha de creación/modificación en `_04 Raw`). En `_06 Output`, al superar **50 archivos activos**, archivar los más antiguos manteniendo ~20–25 visibles. Los agentes ejecutan rotación y archivado automáticamente al detectar que se superan los límites.

### 3. Directrices (`AGENTS.md` y `AGENTS_<slug>.md`)

- **Herencia obligatoria:** al trabajar en un topic, cargar toda la cadena de `AGENTS.md` desde la raíz hasta el topic actual (orden raíz → ancestros → topic). Lo más específico prevalece en caso de conflicto.
- **Gobernanza:** actualizar `AGENTS.md` de forma autónoma con preferencias del usuario y patrones claramente recurrentes del ámbito del topic. Nunca registrar detalles efímeros de una tarea puntual ni sobre-inferir reglas; extremar la cautela cuanto más cerca de la raíz esté el archivo.
- **Adjuntos `AGENTS_<slug>.md`:** usarlos únicamente para contexto opcional o procedimientos de tareas concretas (referenciados en `AGENTS.md`). Las reglas aplicables a todas las tareas del nodo deben permanecer en `AGENTS.md` aunque ocupen más espacio.

### 4. Bitácora (`JOURNAL.md` y `_03 Journal`)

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
- **Rotación autónoma:** al superar **~50 KB** (~800–1000 líneas), extraer el bloque antiguo a `_03 Journal/YYYYMMDD-YYYYMMDD journal.md` (primera y última fecha del bloque) conservando las entradas recientes (~20 entradas o últimos días) en `JOURNAL.md`.

### 5. Wiki (`_02 Wiki`)

- Se crea y modifica **estrictamente bajo petición del usuario**.
- **Por defecto (sobrescribible):** incluye `AGENTS.md` propio (con reglas internas sobre cómo redactar y organizar contenido en la wiki), índice principal (`INDEX.md`) y páginas temáticas enlazadas entre sí mediante hipervínculos relativos.

### 6. CLI core del framework (`_00 AI-Workspace/ct.py` y `ct.ps1`)

Scripts sin dependencias incluidos en `<raíz>/_00 AI-Workspace/` (`ct.py` para Python 3; `ct.ps1` para Windows PowerShell 5.1+). Úsalos prioritariamente cuando estén disponibles:
- `context [topic]` — devuelve la cadena completa de `AGENTS.md` (`raíz → topic`, admite nombre parcial), lista adjuntos `AGENTS_<slug>.md` disponibles y avisa de umbrales de mantenimiento.
- `journal` — genera un hilo cronológico unificado cruzando todos los `JOURNAL.md` (y `_03 Journal/` con `--archived`/`-Archived`); filtros: `--days`/`-Days`, `--since`/`-Since`, `--until`/`-Until`, `--scope`/`-Scope`, `--tag`/`-Tag`, `--query`/`-Query`, `--limit`/`-Limit`.
- `check` — escanea todo el ContextTree detectando `JOURNAL.md` (> 50 KB), `_06 Output/` (> 50 archivos) o `Archived/` (> 300 elementos) que requieran mantenimiento.
- `init <ruta> [--lang en|es]` — inicializa una nueva raíz ContextTree, copia scripts/plantilla y guarda `~/.context-tree.json`.
