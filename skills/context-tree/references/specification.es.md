# Especificación del Framework ContextTree

**Versión:** 1.0.0  
**Fecha:** 2026-11-30  
**Repositorio:** https://github.com/garrese/context-tree-framework

---

## 1. Propósito y principios

**ContextTree** es un framework de organización de workspace y contexto —basado en estructura de carpetas, convenciones de nombres y protocolos operativos— diseñado para trabajar de forma sostenida con agentes de IA sobre un **contexto persistente unificado**.

### Objetivos
- **Continuidad frente a sesiones efímeras:** sustituir chats aislados y carpetas desconectadas por conocimiento, bitácoras, tareas y directrices persistentes en ficheros planos.
- **Independencia de herramienta (agente-agnóstico):** toda la memoria operativa y el conocimiento viven en archivos estándar (principalmente Markdown), sin depender de la memoria interna de un cliente concreto (Claude Code, Codex, Antigravity, Cursor, Gemini CLI, etc.).
- **Cambio de hábito:** cristalizar el resultado de las conversaciones en entregables (`_5 Output`), bitácoras (`JOURNAL.md`), tareas activas (`TODO.md`), directrices (`AGENTS.md`) y conocimiento estructurado (`_2 Wiki` o la raíz del topic).

### Principios de ergonomía
1. **Mínimo anidamiento y creación perezosa:** solo se crean las carpetas y archivos que realmente se necesitan en cada nodo. Lo activo queda visible en el primer nivel; lo histórico se retira a carpetas de archivo.
2. **Ordenación natural por nombre:** toda la estructura está pensada para verse ordenada alfabéticamente por nombre (`_N` para carpetas del framework, `_` para pinear topics abiertos, prefijos `YYMMDD` / `YYMMDD hhmm` para orden cronológico).
3. **Agnóstico de infraestructura:** la especificación describe únicamente el modelo lógico de ficheros y protocolos. Cualquier particularidad de sincronización en nube, backups o entorno local se documenta aparte en el `AGENTS.md` de cada instancia.

---

## 2. Arquitectura fractal: el Nodo (Raíz y Topics)

La **raíz de ContextTree** y cualquier **Topic** comparten exactamente el mismo patrón estructural recursivo. Esto permite trabajar a cualquier escala (desde un ámbito general hasta un subproyecto concreto) con un único conjunto de reglas.

### Estructura de un nodo y autonomía de los agentes

```text
<Nodo>/
├── _0 Journal/          # Históricos rotados de JOURNAL.md (perezosa; sin Archived/)
├── _1 AI-Workspace/     # Espacio de trabajo interno y autónomo de la IA
├── _2 Wiki/             # Conocimiento estructurado compartido humano-IA (Markdown)
├── _3 Raw/              # Fuentes originales externas (inmutables)
├── _4 Input/            # Buzón de entrada del usuario hacia la IA
├── _5 Output/           # Salida por defecto de la IA (informes, análisis, borradores)
├── _6 Topics/           # Subtopics recursivos
├── AGENTS.md            # Directrices, contexto y mapa de recursos clave del nodo
├── AGENTS_<slug>.md     # Directrices ampliadas opcionales bajo demanda
├── JOURNAL.md           # Bitácora activa del nodo
├── TODO.md              # Tareas pendientes activas del nodo (formato abierto)
└── <documentos, ficheros y carpetas propios del topic>
```

> **Regla de creación perezosa:** todos los elementos anteriores son opcionales. Un topic sencillo puede tener únicamente `_3 Raw/`, `_5 Output/`, `AGENTS.md` y sus documentos propios; `_0 Journal/` ni siquiera existe hasta que `JOURNAL.md` rota por primera vez (al ir en `_0`, su creación tardía no rompe la secuencia visual del resto).

| Elemento | Rol | Autonomía del agente |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto, directrices y mapa de recursos clave (herencia raíz → topic) | Autónomo para añadir/refinar reglas recurrentes y punteros a recursos; mayor cautela cuanto más cerca de la raíz; no alterar directrices consolidadas sin motivo ni solicitud del usuario. |
| **`AGENTS_<slug>.md`** | Directrices operativas detalladas bajo demanda | Lectura cuando la tarea lo requiere; misma gobernanza que `AGENTS.md`. |
| **`TODO.md`** | Tareas pendientes activas del nodo (formato abierto) | Libre para consultar, añadir, actualizar y borrar tareas completadas en coordinación con el usuario. |
| **`JOURNAL.md` / `_0 Journal`** | Bitácora cronológica del nodo | **Autónomo por iniciativa propia** aplicando el criterio de relevancia; rota automáticamente al superar ~50 KB. |
| **`_1 AI-Workspace`** | Scripts, herramientas y temporales de la IA | Gestión totalmente autónoma de la IA (su `AGENTS.md` interno solo regula organización/creación dentro de la carpeta; las utilidades importantes van en el `AGENTS.md` padre). |
| **`_2 Wiki`** | Conocimiento estructurado compartido humano-IA | **Estrictamente bajo petición del usuario.** |
| **`_3 Raw`** | Fuentes originales externas (histórico literal) | **Estrictamente solo lectura** (nunca modificar, renombrar ni borrar). |
| **`_4 Input`** | Buzón de entrada usuario → IA | Lectura libre; mover o procesar archivos solo cuando el usuario lo pida o esté definido en `AGENTS.md`. |
| **`_5 Output`** | Salida por defecto de la IA (`YYMMDD hhmm <nombre>.<ext>`) | Escritura libre por defecto; archivar automáticamente en `Archived/` al superar 25 archivos manteniendo ~15 visibles (`Archived/YYYY/` si supera 300 archivados). |
| **`_6 Topics`** | Subtopics recursivos | Crear, renombrar o archivar bajo petición o consenso del usuario. |
| **Raíz del topic** | Documentos, ficheros y carpetas propios del topic | Solo crear, editar o reorganizar con consenso del usuario. |

### Nombres duros vs prefijos blandos
- Los prefijos numéricos (`_0`..`_6`) son **blandos**: separan visualmente las carpetas del framework del contenido propio del topic, sitúan `_0 Journal` al principio para que su aparición tardía no rompa la secuencia y dejan el flujo más activo (`_3 Raw` → `_4 Input` → `_5 Output` → `_6 Topics`) abajo, pegado a los documentos del topic, aunque pueden adaptarse si una instancia lo prefiere.
- Los nombres base (**`Journal`**, **`AI-Workspace`**, **`Wiki`**, **`Raw`**, **`Input`**, **`Output`**, **`Topics`**) son **especificación dura**. Las búsquedas automatizadas y de agentes deben localizar estas carpetas por su nombre base ignorando cualquier prefijo opcional (`_N `).

### ¿Subtopic (`_6 Topics`) o subcarpeta en la raíz del topic?
- **Raíz del topic (documentos y subcarpetas libres):** lugar para los documentos, ficheros y carpetas propios del tema, como borradores, documentos definitivos, colecciones estructuradas, archivos multimedia, scripts u otras herramientas. Su organización interna es totalmente libre.
- **Subtopic en `_6 Topics`:** se crea únicamente cuando una iniciativa dentro del topic necesita su propio ciclo de vida y heredar la estructura del framework (`_3 Raw`, `_5 Output`, `TODO.md`, `JOURNAL.md`, `AGENTS.md`, etc.).

### Contenido interno vs recursos externos
Un topic puede alojar sus archivos directamente o actuar como **capa de contexto** sobre recursos situados fuera de ContextTree (por ejemplo, repositorios de código, aplicaciones instaladas o bibliotecas pesadas de fotos/vídeos). En ese caso, el `AGENTS.md` del topic referencia las rutas o URLs externas correspondientes.

---

## 3. Convenciones de nomenclatura, formato, metadatos y archivado

| Elemento | Formato de nombre | Ejemplo |
| :--- | :--- | :--- |
| **Carpeta raíz** | Libre y singular | `ContextTree`, `My-ContextTree` |
| **Carpetas del framework** | `_[N] <Nombre>` | `_5 Output`, `_6 Topics` |
| **Topic abierto (pineado)** | `_<Nombre corto>` o `_[<ID>] <Nombre corto>` | `_Consultoria` |
| **Topic temporal** | `YYMMDD [<ID>] <Nombre corto>` | `261118 OPS-112 Migracion BD` |
| **Archivos en `_5 Output`** | `YYMMDD hhmm <nombre corto>.<ext>` | `261130 1913 Informe arquitectura.md` |
| **Directrices del nodo** | `AGENTS.md` | `AGENTS.md` |
| **Directrices ampliadas** | `AGENTS_<slug-minusculas-guiones>.md` | `AGENTS_checklist-despliegue.md` |
| **Tareas activas** | `TODO.md` | `TODO.md` |
| **Bitácora activa** | `JOURNAL.md` | `JOURNAL.md` |
| **Bitácora rotada** | `YYMMDD-YYMMDD journal.md` | `250312-260415 journal.md` |

### Formato por defecto de documentos (regla blanda)
- Por defecto, los documentos generados serán **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos para los que Markdown no resulte suficiente.
- Es una **regla blanda**: cualquier instancia o topic puede sobrescribirla en su `AGENTS.md` según el tipo de trabajo.

### Cabeceras de metadatos en documentos generados por IA
Inspirado en la lectura progresiva (*progressive disclosure*) de las skills, los documentos incluyen una cabecera breve al inicio para que agentes (y humanos) puedan evaluar qué contiene cada fichero leyendo solo sus primeras líneas antes de abrirlo entero.

- **En `AGENTS.md` y `AGENTS_<slug>.md`:** incluir YAML frontmatter con `description` — en `AGENTS.md` describe de forma general el topic al que pertenece; en `AGENTS_<slug>.md` describe su alcance y cuándo debe consultarse.
- **En `_5 Output/` (ficheros de generación puntual):** al generarse muchos documentos en esta carpeta, incluir cabecera permite construir índices y filtrar rápidamente. `description` y `model` son **obligatorios**; `tags` es **opcional**.
- **En otros `.md` y `.html` (`_2 Wiki/` y raíz del topic):** la regla es mucho más blanda, ya que suelen editarse de forma iterativa por distintos agentes o por el usuario y su función suele quedar clara por su contexto. Se considera **buena práctica** añadir al menos `description`, sin exigir `model` ni `tags`.
- **NO aplica a:** `JOURNAL.md`, `TODO.md` ni ficheros inmutables en `_3 Raw/`.

**Markdown (`.md`) — YAML Frontmatter:**
```markdown
---
description: Comparativa de costes y latencia entre tres proveedores de almacenamiento para NordCargo.
model: Gemini 4 Pro
tags: [arquitectura, costes, storage]
---

# Comparativa de proveedores de almacenamiento
```
- `description`: una frase concisa sobre qué contiene el documento y para qué sirve *(obligatoria en `_5 Output/`; buena práctica en el resto)*.
- `model`: nombre libre y orientativo con lo que el agente sepa sobre su propio modelo, sin formato fijo; si no dispone de ese dato, indicar `default` *(obligatorio en `_5 Output/`; opcional en el resto)*.
- `tags`: lista breve de etiquetas temáticas *(opcional; cada implementación del framework decide si organizar/restringir los tags o dejarlos libres)*.

**HTML autocontenido (`.html`) — etiquetas `<meta>` en `<head>`:**
```html
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="description" content="Matriz interactiva de riesgos e impacto para la migración de base de datos.">
  <meta name="model" content="Gemini 4 Pro">
  <meta name="keywords" content="migracion, riesgos, base-de-datos">
  <title>Matriz de riesgos — Migración BD</title>
```
- `description` y `model` *(obligatorios en `_5 Output/`, usando `default` si el agente desconoce su modelo; `description` buena práctica en el resto)*, `keywords` *(opcional; cada implementación decide si organizar los tags o dejarlos libres)*.

### Ciclo de vida de los Topics
- **Pinear / despinear:** añadir `_` fija un topic abierto arriba en la ordenación alfabética. Un topic puede cambiar de estado (ganar o perder `_` y fecha) según evolucione.
- **Cierre y archivado:** al cerrar un topic temporal se mueve a `_6 Topics/Archived/`. Si se cierra un topic que era abierto (pineado), se le quita `_`, se le **debe** anteponer fecha `YYMMDD` y se archiva igualmente en `_6 Topics/Archived/`.

### Sistema de archivado (`Archived/` y `Archived/YYYY/`)
- Aplica a carpetas acumulativas: `_3 Raw`, `_5 Output`, `_6 Topics` (no aplica a `_0 Journal`, que almacena directamente sus ficheros históricos sin subcarpeta `Archived/`).
- **Regla plana por defecto:** los elementos archivados se mueven directamente a `Archived/`.
- **Subcarpetas anuales solo bajo volumen alto:** únicamente cuando una carpeta `Archived/` supera los **300 elementos**, se suborganiza por año en `Archived/YYYY/` (según el prefijo de fecha del nombre; en `_3 Raw`, donde se conservan los nombres originales, según año de creación/modificación o criterio del topic).
- **Límite activo en `_5 Output`:** se establece un umbral de **25 archivos activos** en la raíz de `_5 Output/`. Al superarlo, se archivan los más antiguos en `_5 Output/Archived/` manteniendo visibles los **~15 más recientes**.
- **Iniciativa de mantenimiento:** los agentes deben ejecutar la rotación de `JOURNAL.md` y el archivado de `_5 Output/` de forma autónoma cuando detecten que han superado sus umbrales (o ejecutando `ct maintain`).

---

## 4. Sistema de directrices: `AGENTS.md` y `AGENTS_<slug>.md`

`AGENTS.md` actúa como contrato vivo de contexto, reglas y mapa de recursos para los agentes en cada nodo.

### Herencia de contexto
- Al trabajar en un topic, el agente debe cargar **toda la cadena de herencia de `AGENTS.md`**, desde la raíz de ContextTree hasta el topic actual (orden: raíz → ancestros → topic actual). Para ello debe utilizar prioritariamente los scripts del CLI del framework (`_1 AI-Workspace/ct.py` o `ct.ps1 context <topic>`) siempre que estén disponibles.
- **Precedencia:** en caso de contradicción entre niveles, la regla del nivel más específico prevalece sobre la de niveles superiores (salvo restricciones explícitas de alcance global).

### Qué incluir (mapa de recursos del nodo) y qué NO incluir
`AGENTS.md` es la puerta de entrada operativa para los agentes: deben saber al instante qué recursos tienen a su disposición dentro del nodo.

- **SÍ incluir:**
  - Contexto/propósito breve del nodo y reglas o preferencias recurrentes.
  - **Mapa de recursos clave del nodo:** utilidades y scripts en `_1 AI-Workspace/`, temas relevantes en `_2 Wiki/`, scripts o documentos troncales en la raíz del topic, adjuntos `AGENTS_<slug>.md` disponibles y repositorios o carpetas externas.
  - **Detalle progresivo:** menciones breves de una línea (*qué es + cuándo usarlo + ruta o ámbito*), remitiendo instrucciones extensas al propio recurso o a un `AGENTS_<slug>.md` bajo demanda.
  - **Referencias blandas vs exactas:** usar **referencias blandas** (temas o ámbitos en abstracto, sin citar rutas internas concretas) para conocimiento vivo o colecciones susceptibles de reorganizarse o renombrarse (p. ej. los temas cubiertos en `_2 Wiki/` o el contenido de una carpeta de trabajo), dejando que el agente busque a partir del índice o directorio. Reservar las **referencias exactas** (ruta literal) únicamente para puntos de entrada estables o ejecutables que deban invocarse o abrirse sin ambigüedad: scripts clave de `_1 AI-Workspace/`, adjuntos `AGENTS_<slug>.md`, repositorios/carpetas externas y documentos troncales fijos.
- **NO incluir:**
  - Tareas activas o listas de pendientes (van en `TODO.md`).
  - Historial cronológico de cambios (va en `JOURNAL.md`).
  - Inventarios exhaustivos de ficheros puntuales en `_3 Raw/` o `_5 Output/`.
  - Detalles efímeros de una tarea puntual.

### Gobernanza y mantenimiento autónomo
- Los agentes actualizan los `AGENTS.md` de forma autónoma conforme reciben nuevas preferencias del usuario, incorporan recursos clave o detectan patrones claramente recurrentes dentro del ámbito del topic.
- **Cautela proporcional al nivel:** cuanto más arriba en la jerarquía esté el `AGENTS.md` (más cerca de la raíz), mayor cuidado debe tener el agente antes de añadir o modificar reglas. Las directrices ya establecidas no deben alterarse ni eliminarse sin cambios solicitados por el usuario o una razón clara y coherente con nuevas instrucciones.

### Directrices ampliadas (`AGENTS_<slug>.md`)
- Se utilizan para **contexto opcional o procedimientos de tareas concretas** que no necesitan cargarse en todas las sesiones (p. ej. cómo rellenar un formulario recurrente o el checklist de un despliegue puntual). Se crean como ficheros adjuntos `AGENTS_<slug>.md` en el mismo nodo y se referencian con una línea en `AGENTS.md`.
- Los agentes solo leen estos adjuntos cuando la tarea lo requiere.
- **Criterio frente a `AGENTS.md` principal:** no se debe extraer contenido a un adjunto únicamente por su longitud. Si una directriz o bloque de reglas debe aplicarse a **todas** las tareas del nodo, debe permanecer en el `AGENTS.md` principal aunque ocupe más espacio.
- **Diferencia frente a `_2 Wiki`:** `AGENTS_<slug>.md` son **directrices operativas acotadas para la IA**; `_2 Wiki` es **conocimiento estructurado compartido** pensado tanto para consulta humana como de agentes.

---

## 5. Tareas activas: `TODO.md`

Cada nodo puede disponer opcionalmente de un fichero **`TODO.md`** (**creación perezosa**) con las tareas pendientes activas de ese ámbito.

- **Formato abierto:** sin sintaxis rígida; admite listas de tareas, bloques temáticos, prioridades o notas según convenga al topic.
- **Autonomía del agente:** los agentes pueden consultar, añadir pendientes, actualizar estado y **borrar tareas completadas** libremente en coordinación con el usuario.
- **Mantenerlo limpio:** `TODO.md` recoge *lo que queda por hacer*, no el pasado. En lugar de acumular tareas terminadas, se eliminan al completarse; si completar una tarea supone un hito o decisión duradera, se anota en `JOURNAL.md`.

---

## 6. Sistema de bitácora: `JOURNAL.md` y `_0 Journal`

Cada nodo dispone de su propia **bitácora local** (`JOURNAL.md`): en la raíz se registran únicamente cambios globales de ContextTree, y el trabajo concreto se anota en el `JOURNAL.md` de su topic al nivel correspondiente, sin repeticiones entre journals. Así el usuario puede consultar de un vistazo el historial de cualquier topic y los agentes pueden reconstruir cronologías transversales con `ct journal`.

### Ubicación y rotación
- El journal activo vive siempre en la raíz del nodo como **`JOURNAL.md`**.
- La carpeta **`_0 Journal/`** solo se crea la primera vez que se rota `JOURNAL.md`, y guarda directamente los archivos históricos (sin subcarpeta `Archived/`).
- **Criterio de rotación (por tamaño, no por año):** no se rota por cambio de año si el archivo sigue siendo pequeño. Se rota únicamente al superar **~50 KB** (aproximadamente **800–1000 líneas**).
- **Ejecución autónoma:** cuando `JOURNAL.md` supera el umbral (o mediante `ct maintain`):
  1. Extraer el bloque de fechas antiguo a `_0 Journal/YYMMDD-YYMMDD journal.md` (primera y última fecha incluidas en el bloque extraído).
  2. Conservar en `JOURNAL.md` las entradas recientes (por ejemplo, los últimos días o las últimas ~20 entradas) para que el journal activo nunca quede vacío ni pierda el contexto inmediato.

### Formato compacto
Orden cronológico natural (*append* al final del fichero). Múltiples entradas de un mismo día se agrupan bajo un único encabezado de fecha:

```markdown
# 2026-11-30
1015 - #decision - Elegido enfoque de migración por fases para reducir riesgo en producción.
1840 - #hito - Entregado informe final de seguridad (`Informe ejecutivo final.pdf`).
1910 - Incorporado nuevo lote de diagramas en `_3 Raw/`.
```

- **Fecha:** `# YYYY-MM-DD` (ISO-8601 dentro del fichero para lectura inequívoca y filtros de fecha en el CLI).
- **Entrada:** `HHMM - [#tag1 #tag2 - ]<texto conciso>`.
- **Tags:** opcionales; usar únicamente cuando aporten clasificación útil y consistente (p. ej. `#hito`, `#decision`, `#bloqueo`, `#cambio`).
- **Referencias:** citar rutas relativas inline entre comillas invertidas cuando ayude a localizar entregables clave.

### Iniciativa y criterio de escritura
- **Iniciativa obligatoria del agente:** el agente debe llevar la iniciativa y escribir en `JOURNAL.md` **de forma autónoma, sin esperar a que el usuario se lo solicite**, cada vez que ocurra un evento significativo.
- **Regla filtro (*test de utilidad diferida*):** antes de anotar, evaluar si **importará recordar esto al retomar el topic dentro de una semana o un mes**.
- **SÍ escribir:**
  1. **Hito o entregable:** se completa, aprueba o envía un entregable relevante, o el topic cambia de fase/estado.
  2. **Cambio estructural o de alcance:** se crea o archiva un subtopic, se reorganiza la estructura del topic o cambian objetivos/requisitos de fondo.
  3. **Decisión de impacto duradero:** elección de enfoque, arquitectura, proveedor, criterio o descarte importante que condiciona trabajo futuro (no ajustes menores fácilmente reversibles).
  4. **Bloqueo real o cambio de rumbo (y su resolución definitiva):** impedimento grave que detiene el avance u obliga a cambiar de estrategia, así como su desbloqueo final.
- **NO escribir:** errores técnicos menores resueltos dentro de la misma depuración, consultas exploratorias sin conclusiones duraderas, retoques menores de formato o iteraciones descartadas.
- **Inmediatez sin ruido:** registrar cada evento significativo al materializarse. Si el trabajo del mismo día continúa sobre el mismo evento o entregable, actualizar o complementar esa entrada en lugar de fragmentarla en micro-entradas paso a paso.

---

## 7. Sistema de conocimiento: `_2 Wiki`

`_2 Wiki/` almacena conocimiento estructurado en Markdown de uso compartido entre humano y agentes dentro del ámbito del nodo.

- **Mantenimiento bajo petición:** los agentes solo crean o actualizan documentación en `_2 Wiki/` **estrictamente cuando el usuario lo solicita**.
- **Criterios estructurales por defecto** *(sobrescribibles por el usuario en `AGENTS.md`)*:
  - **`AGENTS.md` propio:** pensado únicamente para reglas internas sobre cómo redactar, estructurar y crear contenido nuevo dentro de la wiki.
  - **Índice principal (`INDEX.md`):** punto de entrada que enlaza a las secciones y páginas principales de la wiki.
  - **Navegabilidad estructurada:** organizar los documentos por temáticas y conectarlos entre sí mediante **hipervínculos relativos**, evitando páginas huérfanas o volcados planos sin índice.

---

## 8. Espacio de la IA (`_1 AI-Workspace`) y CLI core del framework

`_1 AI-Workspace/` es el espacio gestionado de forma autónoma por los agentes para scripts, temporales y utilidades internas.

- **Regla de visibilidad (igual mecánica que `_2 Wiki`):** toda utilidad importante y estable disponible en `_1 AI-Workspace/` debe anunciarse y documentarse en el **`AGENTS.md` del nodo padre** para que cualquier agente la conozca desde el inicio. El `AGENTS.md` interno dentro de `_1 AI-Workspace/` se reserva únicamente para reglas internas sobre cómo organizar o crear archivos nuevos allí.

### CLI core (`ct.py` y `ct.ps1`)
El framework incluye un CLI sin dependencias externas en dos versiones equivalentes (`ct.py` en Python 3 y `ct.ps1` en Windows PowerShell 5.1+), alojado en `<raíz>/_1 AI-Workspace/` y documentado en el `AGENTS.md` raíz:

| Subcomando | Función |
| :--- | :--- |
| **`context [topic]`** | Imprime la cadena completa de herencia `AGENTS.md` (`raíz → ancestros → topic`, admite nombre parcial), muestra el `TODO.md` del nodo objetivo si existe, lista adjuntos `AGENTS_<slug>.md` disponibles bajo demanda y avisa de umbrales de mantenimiento. |
| **`journal [filtros]`** | Construye un hilo cronológico unificado cruzando todos los `JOURNAL.md` (y `_0 Journal/` / `Archived/` con `--archived`/`-Archived`), filtrable por días (`--days`/`-Days`), fechas (`--since`/`--until`), subárbol (`--scope`), etiqueta (`--tag`), texto (`--query`) y límite (`--limit`). |
| **`check`** | Escanea todo el ContextTree buscando `JOURNAL.md` (> 50 KB / 900 líneas), carpetas `*Output` (> 25 archivos activos), `Archived/` (> 300 elementos planos) y desfases de versión entre CLI y `AGENTS.md` raíz. |
| **`maintain [opciones]`** | Rota automáticamente los `JOURNAL.md` que superen el umbral a `_0 Journal/YYMMDD-YYMMDD journal.md` y archiva los más antiguos de `*Output` dejando los 15 más recientes activos. Admite `--dry-run`/`-DryRun` y `--scope`/`-Scope`. |
| **`init <ruta>`** | Inicializa una nueva raíz ContextTree, copia la plantilla `AGENTS.md` (`--lang en\|es`), instala `ct.py`/`ct.ps1` en `_1 AI-Workspace/` y registra `~/.context-tree.json`. |

*(Orden de resolución de raíz en el CLI: `--root` → autodetección hacia arriba desde el directorio actual o la ubicación del propio script → `~/.context-tree.json` → `CONTEXT_TREE_ROOT`. Esto permite convivir con varias instancias de ContextTree —p. ej. trabajo y personal— en un mismo equipo sin cruzarlas).*

*(El framework sigue funcionando al 100 % en texto plano sin ejecutar scripts; el CLI acelera y vuelve deterministas las tareas repetitivas de los agentes).*

---

## 9. Ejemplo de árbol de trabajo

```text
ContextTree/
├── _0 Journal/
│   └── 250201-260730 journal.md                # Creada tras la primera rotación del journal raíz
├── _1 AI-Workspace/
│   ├── AGENTS.md                               # Reglas internas para organizar archivos en _1 AI-Workspace
│   ├── ct.ps1                                  # CLI core (Windows PowerShell)
│   └── ct.py                                   # CLI core (Python 3)
├── _2 Wiki/
│   ├── AGENTS.md
│   ├── INDEX.md
│   └── herramientas/
│       └── comandos-utiles.md
├── _4 Input/
│   └── ideas-pendientes.txt
├── _5 Output/
│   ├── Archived/
│   │   ├── 251018 1420 Resumen libros Q3.md
│   │   └── 251102 1000 Balance anual.md
│   ├── 261104 0915 Comparativa portatiles trabajo.html
│   └── 261128 1830 Guia rapida atajos.md
├── _6 Topics/
│   ├── _Consultoria/                           # Nivel 1 (ámbito abierto)
│   │   ├── _6 Topics/
│   │   │   ├── _Plataforma Logistica NordCargo/  # Nivel 2 (proyecto abierto)
│   │   │   │   ├── _2 Wiki/
│   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   ├── INDEX.md
│   │   │   │   │   └── api-aduanas.md
│   │   │   │   ├── _3 Raw/
│   │   │   │   │   └── contrato-marco-nordcargo.pdf
│   │   │   │   ├── _4 Input/
│   │   │   │   │   └── actas-reunion-octubre.txt
│   │   │   │   ├── _5 Output/
│   │   │   │   │   ├── 261002 1105 Resumen reunion kickoff.md
│   │   │   │   │   └── 261014 1640 Matriz riesgos integracion.html
│   │   │   │   ├── _6 Topics/
│   │   │   │   │   ├── _modulo-tracking/       # Nivel 3 (repositorio externo)
│   │   │   │   │   │   ├── _5 Output/
│   │   │   │   │   │   │   └── 261112 0930 Analisis latencia GPS.html
│   │   │   │   │   │   ├── AGENTS.md           # Referencia al repositorio local externo
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   └── TODO.md
│   │   │   │   │   ├── 261118 OPS-112 Migracion BD/  # Nivel 3 (tarea temporal)
│   │   │   │   │   │   ├── _3 Raw/
│   │   │   │   │   │   │   └── esquema-produccion.sql
│   │   │   │   │   │   ├── _5 Output/
│   │   │   │   │   │   │   ├── 261119 1045 Estimacion tiempos corte.html
│   │   │   │   │   │   │   └── 261119 1605 Plan rollback.md
│   │   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   │   ├── AGENTS_checklist-despliegue.md
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   ├── TODO.md
│   │   │   │   │   │   └── Procedimiento migracion v2.md
│   │   │   │   │   └── Archived/
│   │   │   │   │       └── 260410 PoC Motor Rutas/
│   │   │   │   │           ├── AGENTS.md
│   │   │   │   │           └── 260428 Conclusiones PoC.md
│   │   │   │   ├── scripts/                    # Scripts propios del topic en su raíz
│   │   │   │   │   └── simulador-tarifas.html
│   │   │   │   ├── AGENTS.md
│   │   │   │   ├── JOURNAL.md
│   │   │   │   └── TODO.md
│   │   │   └── 260915 Auditoria Seguridad FinCore/  # Nivel 2 (proyecto temporal)
│   │   │       ├── _3 Raw/
│   │   │       │   └── arquitectura-actual-fincore.pdf
│   │   │       ├── _5 Output/
│   │   │       │   └── 260922 1140 Informe vulnerabilidades.html
│   │   │       ├── AGENTS.md
│   │   │       ├── JOURNAL.md
│   │   │       └── Informe ejecutivo final.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 260301 Reforma Vivienda/                # Nivel 1 (sin subtopics; subcarpetas propias)
│       ├── _2 Wiki/
│       │   ├── AGENTS.md
│       │   ├── INDEX.md
│       │   └── materiales-y-proveedores.md
│       ├── _3 Raw/
│       │   └── presupuesto-constructora-A.pdf
│       ├── _5 Output/
│       │   └── 260318 1920 Comparativa presupuestos.html
│       ├── AGENTS.md
│       ├── JOURNAL.md
│       ├── TODO.md
│       ├── Licencias/
│       │   └── Licencia obra menor aprobada.pdf
│       └── Planos/
│           └── Plano distribucion definitivo.pdf
├── AGENTS.md                                   # Reglas del framework, prefs globales y mapa raíz
├── JOURNAL.md                                  # Bitácora global de ContextTree
└── TODO.md                                     # Tareas pendientes globales (opcional)
```
