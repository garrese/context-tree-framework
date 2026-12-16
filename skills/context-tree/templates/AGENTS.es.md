---
description: Reglas del Framework ContextTree y contexto global del espacio de trabajo.
---

# Framework ContextTree

> v1.3.0 · [context-tree-framework](https://github.com/garrese/context-tree-framework)

Este directorio sigue el **Framework ContextTree** (aplica de forma recursiva a la raíz y a todos sus topics) para mantener contexto persistente y agnóstico de herramienta en ficheros planos: entregables (`_Output`), bitácoras (`JOURNAL.md`), tareas activas (`TODO.md`), contexto y directrices (`AGENTS.md`), espacios reutilizables (`__AI-Workspace`) y conocimiento estructurado (`__Wiki`).

Cualquier regla del framework puede adaptarse editando directamente este bloque en el `AGENTS.md` raíz (autonomía `explicit`; tenerlo en cuenta al actualizar de versión) o redefiniéndola en `# Contexto curado` o en un topic concreto.

## 1. Estructura fractal del nodo y autonomía

Raíz y topics comparten la misma estructura. Todo elemento es opcional (**creación perezosa**). Los prefijos (`__` auxiliares arriba, `_` flujo principal abajo) son blandos; los **nombres base son estándar** para búsquedas ignorando cualquier prefijo (incluidos numéricos heredados).

**Niveles de autonomía:**
- **`explicit`**: actuar únicamente ante orden explícita o confirmación previa del usuario.
- **`coordinated`**: actuar sin permiso previo cuando el cambio esté acordado, sea implícito en la tarea o responda a una corrección o mantenimiento evidente, **avisando siempre al usuario**; pedir confirmación ante cambios estructurales, destructivos o dudosos.
- **`free`**: autonomía total por iniciativa propia, sin necesidad de permiso ni aviso.

| Elemento | Rol y formato | Autonomía |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto y directrices recurrentes del nodo | zona `explicit` + zona `free` (por defecto) |
| **`AGENTS_<slug>.md`** | **AGENTS anexo** para tareas concretas (minúsculas con guiones; bajo demanda) | zona `explicit` + zona `free` (por defecto) |
| **`TODO.md`** | Tareas pendientes activas del nodo (formato abierto) | `coordinated` |
| **`JOURNAL.md`** | Bitácora activa del nodo (rota en `__Journal/` > ~50 KB) | `free` |
| **`__AI-Workspace/`** | Scripts, temporales, utilidades de la IA y memos (`memos/YYMMDD <nombre>.md`; archiva > **25** → **15**) | `free` |
| **`__Wiki/`** | Conocimiento estructurado compartido humano-IA (Markdown) | `coordinated` |
| **`_Input/`** | Material de entrada y fuentes externas originales aportadas por el usuario | `explicit` (`_INDEX.md`: `free`) |
| **`_Output/`** | Salida de la IA (`YYMMDD hhmm <nombre>.<ext>`); archiva > **25 archivos** (deja ~15) | `coordinated` |
| **`_Topics/`** | Subtopics recursivos | `coordinated` |
| **Raíz del topic** | Documentos, ficheros y carpetas propios del tema (borradores, definitivos, colecciones, multimedia, scripts o herramientas) | `coordinated` |

- **`_Input/_INDEX.md` (`free` proactivo):** como los ficheros originales de `_Input/` no llevan metadatos, los agentes crean y mantienen proactivamente `_Input/_INDEX.md` con una breve descripción de sus documentos y estructura (sin alterar los originales ni archivar `_INDEX.md`).
- **Subtopic vs. subcarpeta en raíz:** crear subtopic en `_Topics/` solo cuando necesite ciclo de vida y estructura propios; para el resto, usar carpetas libres en la raíz del topic.
- **Recursos externos:** un topic puede actuar como capa de contexto sobre repositorios, apps o carpetas externas referenciándolos en su `AGENTS.md`.

## 2. Nomenclatura, formato, metadatos y archivado

- **Topics:** abiertos/pineados como `_<Nombre corto>` o `_[<ID>] <Nombre corto>`; temporales como `YYMMDD [<ID>] <Nombre corto>` (pueden pinearse o despinearse). Al cerrar un topic abierto, quitar `_`, anteponer obligatoriamente `YYMMDD` y mover a `_Topics/Archived/`.
- **Formato de documentos:** **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos.
- **Metadatos en documentos generados por IA:** cabecera breve al inicio para evaluar el fichero sin leerlo entero (no aplica a `JOURNAL.md`, `TODO.md` ni a ficheros externos de `_Input/`):
  - **En `AGENTS.md` y `AGENTS anexo` (`AGENTS_<slug>.md`):** YAML frontmatter con `description`. En `AGENTS.md`, describir en 1 frase concreta **de qué trata el topic y su alcance real**, sin muletillas meta (*«directrices, contexto o reglas del topic»*); en un `AGENTS anexo`, indicar para qué tarea sirve y cuándo consultarlo.
  - **En `_Output/` (`description` y `model` obligatorios; `tags`/`keywords` opcional):**
    - Markdown (YAML frontmatter): `description` (1 frase), `model` (nombre orientativo del modelo o `default` si se desconoce), `tags` (opcional, libres u organizados según instancia).
      ```markdown
      ---
      description: Comparativa de costes y latencia entre tres proveedores de almacenamiento.
      model: Gemini 4 Pro
      tags: [arquitectura, costes]
      ---
      ```
    - HTML (en `<head>`): `<meta name="description" content="...">`, `<meta name="model" content="...">` y `<meta name="keywords" content="...">` (opcional).
  - **En `__Wiki/`, `__AI-Workspace/memos/` y raíz del topic:** incluir `description` en `memos/` (1 frase con el hilo) y buena práctica en `__Wiki/` y raíz, sin exigir `model` ni `tags`.
- **Archivado y mantenimiento autónomo:** aplica a carpetas acumulativas (`_Input`, `_Output`, `_Topics`, `__AI-Workspace/memos`; no a `__Journal`). Archivar sirve únicamente para mantener manejable la navegación del primer nivel y **no implica obsolescencia ni descarte**: el contenido archivado sigue siendo patrimonio consultable del nodo. Archivar en plano en `Archived/` y subdividir en `Archived/YYYY/` solo al superar **300 elementos** (por prefijo de fecha, o fecha de archivo en `_Input`). Ejecutar rotación de `JOURNAL.md` y archivado de `_Output/` y `__AI-Workspace/memos/` (> 25 → ~15 visibles) automáticamente al superar los umbrales (o vía `ct maintain`) **solo desde entornos con capacidad de ejecutar scripts**.

## 3. Directrices (`AGENTS.md` y `AGENTS anexo`)

- **Herencia obligatoria:** al trabajar en un topic, cargar toda la cadena `raíz → ancestros → topic` (priorizando `ct context <topic>`). Lo más específico prevalece en caso de conflicto.
- **Estructura en dos zonas y precedencia:** al crear `AGENTS.md` o un `AGENTS anexo`, delimitar dos secciones H1:
  - **`# Contexto curado` (`explicit`)**: reglas finas, decisiones firmes, preferencias estables o contexto que el usuario quiere proteger.
  - **`# Contexto de trabajo` (`free`)**: contexto operativo, vivo o de menor supervisión que los agentes construyen y mantienen de forma autónoma.
  - **Zona de escritura y precedencia:** `# Contexto de trabajo` es el destino por defecto de los agentes (incluida cualquier petición general de añadir reglas, decisiones o preferencias en `AGENTS.md`); `# Contexto curado` solo lo edita el usuario o un agente ante orden explícita dirigida a esa zona (o confirmación previa). Si se personalizan los niveles de autonomía, el usuario elige sus propias cabeceras. Ante conflicto entre zonas, prevalece `# Contexto curado`.
- **Iniciativa proactiva y límites de alcance:** construir, refinar y podar proactivamente en `# Contexto de trabajo` cualquier contexto duradero que ahorre repetir explicaciones en futuras sesiones —por ejemplo, sobre el **usuario** (perfil, rol, forma de trabajar), la **organización, negocio o dominio** del topic, el **entorno técnico y herramientas**, o **convenciones, preferencias y trampas conocidas**— sin limitarse a estos ámbitos. Mantenerlo conciso y eliminar lo obsoleto. **No incluir** tareas activas (`TODO.md`), historial (`JOURNAL.md`), inventarios de `_Input/`, `_Output/` o `_Topics/`, ni memos de un hilo concreto en curso (`__AI-Workspace/memos/`).
- **Referencias a recursos (blandas vs. exactas) y `AGENTS.md` de subcarpetas:** referenciar en `AGENTS.md` solo recursos clave que el agente necesite conocer de entrada (utilidades en `__AI-Workspace/`, ámbitos de `__Wiki/`, documentos troncales, `AGENTS anexo`, repos/rutas externas), **excluyendo subtopics de `_Topics/`** (descubribles por nombre, `description` o `ct topics`, salvo dependencias transversales reales). Usar **referencias blandas** (ámbitos en abstracto) para conocimiento vivo o carpetas reorganizables (`__Wiki/`) y **referencias exactas** (ruta literal) para puntos de entrada estables o ejecutables. Cualquier subcarpeta interna (`__Wiki/`, `__AI-Workspace/` o subcarpetas de raíz) puede tener su propio `AGENTS.md` solo para reglas sobre **cómo organizar o trabajar dentro**; *qué contiene y cuándo acudir* va en el `AGENTS.md` del nodo padre.
- **`AGENTS anexo` (`AGENTS_<slug>.md`):** usarlos solo para contexto opcional o procedimientos de tareas concretas (referenciados en `AGENTS.md`). Las reglas aplicables a todas las tareas del nodo permanecen en `AGENTS.md` aunque ocupen más espacio.

## 4. Tareas activas (`TODO.md`)

- Formato abierto para pendientes activos del nodo (`coordinated`): añadir pendientes, actualizar estado y **borrar tareas completadas** (si lo completado es un hito o decisión duradera, registrarlo en `JOURNAL.md`, no acumularlo aquí).

## 5. Bitácora (`JOURNAL.md` y `__Journal`)

- **Iniciativa obligatoria (`free`):** escribir autónomamente en cuanto ocurra un evento significativo (raíz solo cambios globales; el trabajo concreto va en el `JOURNAL.md` de su topic, sin duplicar entre niveles).
- **Formato compacto** (orden inverso, *prepend* al inicio: fechas y entradas más recientes arriba, antiguas abajo; tags opcionales; rutas relativas inline):
  ```markdown
  # YYYY-MM-DD
  HHMM - #tag - Texto conciso del evento más reciente (`ruta/referencia.md`).
  HHMM - Evento anterior del mismo día sin tags.
  ```
- **Criterio** (*¿importará recordar esto en una semana o un mes?*):
  - **SÍ:** hitos/entregables relevantes o cambios de fase; cambios estructurales o de alcance (crear/archivar subtopics, requisitos de fondo); decisiones duraderas; bloqueos reales o cambios de rumbo y su resolución.
  - **NO:** errores menores de depuración rutinaria, consultas exploratorias sin conclusión duradera, retoques menores o borradores descartados.
  - **Inmediatez sin ruido:** anotar al materializarse el evento; si el mismo día sigue el trabajo sobre lo mismo, actualizar o complementar la entrada en vez de fragmentarla.
- **Rotación autónoma:** al superar **~50 KB** (~800–1000 líneas), extraer el bloque antiguo a `__Journal/YYMMDD-YYMMDD journal.md` conservando las entradas recientes (~20 entradas o últimos días) en `JOURNAL.md`.

## 6. Wiki (`__Wiki`)

- Conocimiento compartido en Markdown (`coordinated`): página principal (`_HOME.md`), páginas temáticas conectadas con hipervínculos relativos y, opcionalmente, `AGENTS.md` propio con reglas internas de redacción y organización.

## 7. Espacio de la IA (`__AI-Workspace`)

### Memos (`__AI-Workspace/memos/`)

- **Propósito y escritura (`free`, carga bajo demanda):** memoria de trabajo temporal para un hilo concreto (investigación, depuración compleja, diseño abierto) cuyo contexto intermedio costaría reconstruir si el chat se cortara. Un fichero `YYMMDD <nombre>.md` por hilo (con frontmatter `description`), actualizado incrementalmente in-place durante el turno (reescribiendo/condensando el estado vigente: estado actual, caminos descartados y por qué, pistas e hipótesis vivas; sin transcribir el chat ni apilar logs).
- **Frontera con el resto de elementos:** si el contexto será útil al abrir el topic para *otra* tarea distinta en el futuro, va en `AGENTS.md` (`# Contexto de trabajo`); si solo importa al retomar *este* hilo, va en `memos/`. **No va aquí:** contexto duradero (`AGENTS.md`), lista limpia de pendientes (`TODO.md`), hitos cerrados (`JOURNAL.md`) ni entregables para el usuario (`_Output/`).
- **Archivado (sin borrado):** al detectar un hilo claramente cerrado o superado, promocionar lo duradero a su destino y mover el fichero a `memos/Archived/`; al superar **25 activos**, archivar los más antiguos dejando **15 visibles**.

### CLI core (`ct.py` y `ct.ps1`)

Scripts sin dependencias en `<raíz>/__AI-Workspace/` (`ct.py` Python 3; `ct.ps1` PowerShell 5.1+). Úsalos prioritariamente cuando estén disponibles. En entornos sin ejecución de scripts ni acceso al CLI (p. ej., agentes web o cloud mediante conectores), aplicar igualmente todas las reglas del framework —incluida la carga de la cadena completa de `AGENTS.md`— con las herramientas disponibles, omitiendo únicamente el mantenimiento automático por umbrales (rotación y archivado):
- `context [topic]` — imprime la cadena `AGENTS.md` (`raíz → topic`, admite nombre parcial), el `TODO.md` objetivo, lista `AGENTS anexo` y memos activos (`__AI-Workspace/memos/`), y avisa de umbrales.
- `topics [topic] [--recursive/-Recursive] [--archived/-Archived]` — lista subtopics de la raíz o de un topic con la `description` de su `AGENTS.md`.
- `search [query]` — búsqueda por capas y catálogo de metadatos (`description`, `tags`/`keywords`). Por defecto busca en `agents,wiki` incluyendo `Archived/` (activos primero; `--not-archived`/`-NotArchived` para excluirlos). Soporta `--layers`, `--include`, `--deep`, `--all`, `--scope` (varios topics separados por `,`), `--tag`, `--meta-only`, `-C`/`--context`, `--max-matches` y `--limit` (20 por defecto, `0` sin límite). Sin `query`, lista el catálogo de metadatos.
- `journal` — hilo cronológico unificado (incluye `__Journal/` y `Archived/` por defecto; `--not-archived`/`-NotArchived` para excluirlos; filtros `--days`, `--since`, `--until`, `--scope` multi-topic, `--tag`, `--query`, `--limit`).
- `check` — comprueba umbrales (`JOURNAL.md`, `_Output/`, `memos/`, `Archived/`) y desfase de versión entre CLI y `AGENTS.md` raíz.
- `maintain [--dry-run] [--scope <topics>]` — rota `JOURNAL.md` y archiva `_Output/` y `__AI-Workspace/memos/` dejando los 15 más recientes.
- `init <ruta> [--lang en|es]` — inicializa una nueva raíz ContextTree, instala plantilla/scripts y guarda `~/.context-tree.json`.

# Contexto curado

# Contexto de trabajo
