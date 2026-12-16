# Especificación del Framework ContextTree

**Versión:** 1.3.0  
**Fecha:** 2026-12-16  
**Repositorio:** https://github.com/garrese/context-tree-framework

---

## 1. Propósito y principios

**ContextTree** es un framework de organización de workspace y contexto —basado en estructura de carpetas, convenciones de nombres y protocolos operativos— diseñado para trabajar de forma sostenida con agentes de IA sobre un **contexto persistente unificado**.

### Objetivos
- **Continuidad frente a sesiones efímeras:** sustituir chats aislados y carpetas desconectadas por conocimiento, bitácoras, tareas, memos y directrices persistentes en ficheros planos.
- **Independencia de herramienta (agente-agnóstico):** toda la memoria operativa y el conocimiento viven en archivos estándar (principalmente Markdown), sin depender de la memoria interna de un cliente concreto (Claude Code, Codex, Antigravity, Cursor, Gemini CLI, etc.).
- **Cambio de hábito:** cristalizar el resultado de las conversaciones en entregables (`_Output`), bitácoras (`JOURNAL.md`), tareas activas (`TODO.md`), contexto y directrices (`AGENTS.md`), espacios reutilizables (`__AI-Workspace`) y conocimiento estructurado (`__Wiki`).

### Principios de ergonomía
1. **Mínimo anidamiento y creación perezosa:** solo se crean las carpetas y archivos que realmente se necesitan en cada nodo. Lo reciente o activo queda visible en el primer nivel, mientras que los elementos más antiguos pasan a carpetas de archivo únicamente para mantener cómoda la navegación (sin quedar obsoletos ni excluidos de consulta).
2. **Ordenación natural por nombre:** toda la estructura está pensada para verse ordenada alfabéticamente por nombre (`__` para carpetas auxiliares arriba, `_` para el flujo principal abajo, `_` para pinear topics abiertos, prefijos `YYMMDD` / `YYMMDD hhmm` para orden cronológico).
3. **Agnóstico de infraestructura:** la especificación describe únicamente el modelo lógico de ficheros y protocolos. Cualquier particularidad de sincronización en nube, backups o entorno local se documenta aparte en el `AGENTS.md` de cada instancia.

---

## 2. Arquitectura fractal: el Nodo (Raíz y Topics)

La **raíz de ContextTree** y cualquier **Topic** comparten exactamente el mismo patrón estructural recursivo. Esto permite trabajar a cualquier escala (desde un ámbito general hasta un subproyecto concreto) con un único conjunto de reglas.

### Estructura de un nodo

```text
<Nodo>/
├── __AI-Workspace/      # Espacio interno autónomo de la IA (scripts, temporales, memos/)
├── __Journal/           # Históricos rotados de JOURNAL.md (perezosa; sin Archived/)
├── __Wiki/              # Conocimiento estructurado compartido humano-IA (Markdown)
├── _Input/              # Material de entrada y fuentes externas originales del usuario
├── _Output/             # Salida de la IA (informes, análisis, borradores)
├── _Topics/             # Subtopics recursivos
├── AGENTS.md            # Directrices y contexto recurrente del nodo
├── AGENTS_<slug>.md     # AGENTS anexo opcional bajo demanda
├── JOURNAL.md           # Bitácora activa del nodo
├── TODO.md              # Tareas pendientes activas del nodo (formato abierto)
└── <documentos, ficheros y carpetas propios del topic>
```

> **Regla de creación perezosa:** todos los elementos anteriores son opcionales. Un topic sencillo puede tener únicamente `_Input/`, `_Output/`, `AGENTS.md` y sus documentos propios; `__Journal/` ni siquiera existe hasta que `JOURNAL.md` rota por primera vez.
>
> **Personalización:** cualquier regla del framework puede adaptarse editando directamente el bloque `# Framework ContextTree` en el `AGENTS.md` raíz (autonomía `explicit`; tenerlo en cuenta al actualizar de versión) o redefiniéndola en `# Contexto curado` o en un topic concreto.

### Niveles de autonomía

ContextTree define tres niveles de autonomía, con identificadores comunes en inglés para todos los idiomas.

| Nivel | Comportamiento del agente |
| :--- | :--- |
| **`explicit`** | Actuar únicamente ante orden explícita o confirmación previa del usuario. |
| **`coordinated`** | Actuar sin permiso previo cuando el cambio esté acordado, sea implícito en la tarea o responda a una corrección o mantenimiento evidente, **avisando siempre al usuario**; pedir confirmación ante cambios estructurales, destructivos o dudosos. |
| **`free`** | Autonomía total por iniciativa propia, sin necesidad de permiso ni aviso. |

### Autonomía por elemento

| Elemento | Rol | Autonomía |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto y directrices recurrentes del nodo (herencia raíz → topic) | zona `explicit` + zona `free` (por defecto) |
| **`AGENTS_<slug>.md`** | **AGENTS anexo** con directrices operativas bajo demanda | zona `explicit` + zona `free` (por defecto) |
| **`TODO.md`** | Tareas pendientes activas del nodo (formato abierto) | `coordinated` |
| **`JOURNAL.md`** | Bitácora activa del nodo (rota en `__Journal/` > ~50 KB) | `free` |
| **`__AI-Workspace/`** | Scripts, herramientas, temporales y memos (`memos/YYMMDD <nombre>.md`; archiva > 25 → 15) | `free` |
| **`__Wiki/`** | Conocimiento estructurado compartido humano-IA (Markdown) | `coordinated` |
| **`_Input/`** | Material de entrada y fuentes externas originales aportadas por el usuario; incluye `_INDEX.md` con breve descripción del contenido | `explicit` (`_INDEX.md`: `free`) |
| **`_Output/`** | Salida de la IA (`YYMMDD hhmm <nombre>.<ext>`); archiva automáticamente en `Archived/` > 25 archivos dejando ~15 visibles | `coordinated` |
| **`_Topics/`** | Subtopics recursivos | `coordinated` |
| **Raíz del topic** | Documentos, ficheros y carpetas propios del topic | `coordinated` |

### Nombres duros vs prefijos blandos
- Los prefijos (**`__`** para carpetas auxiliares arriba, **`_`** para el flujo principal justo encima del contenido del topic) son **blandos**: mantienen ambos grupos ordenados de forma limpia sin necesidad de recordar números, permitiendo que cada instancia ajuste prefijos si lo prefiere.
- Los nombres base (**`AI-Workspace`**, **`Journal`**, **`Wiki`**, **`Input`**, **`Output`**, **`Topics`**) son **especificación dura**. Las búsquedas automatizadas y de agentes deben localizar estas carpetas por su nombre base ignorando cualquier prefijo opcional (incluidos prefijos numéricos `_N ` heredados).

### ¿Subtopic (`_Topics`) o subcarpeta en la raíz del topic?
- **Raíz del topic (documentos y subcarpetas libres):** lugar para los documentos, ficheros y carpetas propios del tema, como borradores, documentos definitivos, colecciones estructuradas, archivos multimedia, scripts u otras herramientas. Su organización interna es totalmente libre.
- **Subtopic en `_Topics`:** se crea únicamente cuando una iniciativa dentro del topic necesita su propio ciclo de vida y heredar la estructura del framework (`_Input`, `_Output`, `TODO.md`, `JOURNAL.md`, `AGENTS.md`, etc.).

### Contenido interno vs recursos externos
Un topic puede alojar sus archivos directamente o actuar como **capa de contexto** sobre recursos situados fuera de ContextTree (por ejemplo, repositorios de código, aplicaciones instaladas o bibliotecas pesadas de fotos/vídeos). En ese caso, el `AGENTS.md` del topic referencia las rutas o URLs externas correspondientes.

---

## 3. Convenciones de nomenclatura, formato, metadatos y archivado

| Elemento | Formato de nombre | Ejemplo |
| :--- | :--- | :--- |
| **Carpeta raíz** | Libre y singular | `ContextTree`, `My-ContextTree` |
| **Carpetas auxiliares del framework** | `__<Nombre>` | `__AI-Workspace`, `__Journal`, `__Wiki` |
| **Carpetas principales del framework** | `_<Nombre>` | `_Input`, `_Output`, `_Topics` |
| **Topic abierto (pineado)** | `_<Nombre corto>` o `_[<ID>] <Nombre corto>` | `_Consultoria` |
| **Topic temporal** | `YYMMDD [<ID>] <Nombre corto>` | `261118 OPS-112 Migracion BD` |
| **Archivos en `_Output`** | `YYMMDD hhmm <nombre corto>.<ext>` | `261130 1913 Informe arquitectura.md` |
| **Directrices del nodo** | `AGENTS.md` | `AGENTS.md` |
| **AGENTS anexo** | `AGENTS_<slug-minusculas-guiones>.md` | `AGENTS_checklist-despliegue.md` |
| **Tareas activas** | `TODO.md` | `TODO.md` |
| **Bitácora activa** | `JOURNAL.md` | `JOURNAL.md` |
| **Bitácora rotada** | `YYMMDD-YYMMDD journal.md` | `250312-260415 journal.md` |
| **Memo (nota de trabajo temporal)** | `__AI-Workspace/memos/YYMMDD <nombre>.md` | `261119 debug-latencia-gps.md` |

### Formato de documentos
- Los documentos generados serán **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos para los que Markdown no resulte suficiente.

### Cabeceras de metadatos en documentos generados por IA
Inspirado en la lectura progresiva (*progressive disclosure*) de las skills, los documentos incluyen una cabecera breve al inicio para que agentes (y humanos) puedan evaluar qué contiene cada fichero leyendo solo sus primeras líneas antes de abrirlo entero.

- **En `AGENTS.md` y `AGENTS anexo` (`AGENTS_<slug>.md`):** incluir YAML frontmatter con `description`. En `AGENTS.md`, debe describir en 1 frase concreta **de qué trata el topic y su alcance real**, evitando muletillas meta redundantes sobre la función del propio fichero (p. ej. ✅ `Migración de la base de datos de NordCargo de Oracle a PostgreSQL y plan de rollback.` frente a ❌ `Directrices, contexto libre y recursos de trabajo del topic de migración.`). En un `AGENTS anexo`, debe indicar para qué tarea concreta sirve y cuándo debe consultarse.
- **En `_Output/` (ficheros de generación puntual):** al generarse muchos documentos en esta carpeta, incluir cabecera permite construir índices y filtrar rápidamente. `description` y `model` son **obligatorios**; `tags` es **opcional**.
- **En `__AI-Workspace/memos/`:** YAML frontmatter con `description` (1 frase indicando qué hilo o subtarea cubre), usado por `ct context` para listar memos activos sin leer su contenido.
- **En otros `.md` y `.html` (`__Wiki/` y raíz del topic):** la regla es mucho más blanda, ya que suelen editarse de forma iterativa por distintos agentes o por el usuario y su función suele quedar clara por su contexto. Se considera **buena práctica** añadir al menos `description`, sin exigir `model` ni `tags`.
- **NO aplica a:** `JOURNAL.md`, `TODO.md` ni a los ficheros externos en `_Input/`. Para suplir esa falta de autodescripción en `_Input/`, los agentes crean y mantienen de forma proactiva (**`free`**) un fichero **`_Input/_INDEX.md`** con una breve descripción de los documentos y la estructura de la carpeta (sin alterar los ficheros originales ni archivar `_INDEX.md`).

**Markdown (`.md`) — YAML Frontmatter:**
```markdown
---
description: Comparativa de costes y latencia entre tres proveedores de almacenamiento para NordCargo.
model: Gemini 4 Pro
tags: [arquitectura, costes, storage]
---

# Comparativa de proveedores de almacenamiento
```
- `description`: una frase concisa sobre qué contiene el documento y para qué sirve *(obligatoria en `_Output/`; buena práctica en el resto)*.
- `model`: nombre libre y orientativo con lo que el agente sepa sobre su propio modelo, sin formato fijo; si no dispone de ese dato, indicar `default` *(obligatorio en `_Output/`; opcional en el resto)*.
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
- `description` y `model` *(obligatorios en `_Output/`, usando `default` si el agente desconoce su modelo; `description` buena práctica en el resto)*, `keywords` *(opcional; cada implementación decide si organizar los tags o dejarlos libres)*.

### Ciclo de vida de los Topics
- **Pinear / despinear:** añadir `_` fija un topic abierto arriba en la ordenación alfabética. Un topic puede cambiar de estado (ganar o perder `_` y fecha) según evolucione.
- **Cierre y archivado:** al cerrar un topic temporal se mueve a `_Topics/Archived/`. Si se cierra un topic que era abierto (pineado), se le quita `_`, se le **debe** anteponer fecha `YYMMDD` y se archiva igualmente en `_Topics/Archived/`.

### Sistema de archivado (`Archived/` y `Archived/YYYY/`)
- **Propósito (higiene de navegación, no obsolescencia):** archivar sirve únicamente para mantener manejable la navegación del primer nivel (p. ej., evitar cientos de archivos sueltos en `_Output/`). Lo archivado **no** es obsoleto ni descartado: sigue siendo patrimonio consultable del nodo y no debe excluirse por sistema de las búsquedas.
- Aplica a carpetas acumulativas: `_Input`, `_Output`, `_Topics`, `__AI-Workspace/memos` (no aplica a `__Journal`, que almacena directamente sus ficheros históricos sin subcarpeta `Archived/`).
- **Regla plana por defecto:** los elementos archivados se mueven directamente a `Archived/`.
- **Subcarpetas anuales solo bajo volumen alto:** únicamente cuando una carpeta `Archived/` supera los **300 elementos**, se suborganiza por año en `Archived/YYYY/` (según el prefijo de fecha del nombre; en `_Input`, donde se conservan los nombres originales, según año de creación/modificación o criterio del topic).
- **Límites activos:**
  - En `_Output/` y `__AI-Workspace/memos/`: umbral de **25 archivos activos**; al superarlo, archivar los más antiguos en `Archived/` manteniendo los **15 más recientes** visibles (sin borrado automático, para conservar pistas si un proyecto se retoma meses después).
- **Iniciativa de mantenimiento:** los agentes ejecutan la rotación de `JOURNAL.md` y el archivado de `_Output/` y `__AI-Workspace/memos/` de forma autónoma al superar sus umbrales (o ejecutando `ct maintain`) **únicamente desde entornos con capacidad de ejecutar scripts**.

---

## 4. Sistema de directrices: `AGENTS.md` y `AGENTS anexo`

`AGENTS.md` actúa como contrato vivo de contexto y reglas recurrentes para los agentes en cada nodo.

### Herencia de contexto
- Al trabajar en un topic, el agente debe cargar **toda la cadena de herencia de `AGENTS.md`**, desde la raíz de ContextTree hasta el topic actual (orden: raíz → ancestros → topic actual), usando prioritariamente los scripts del CLI (`__AI-Workspace/ct.py` o `ct.ps1 context <topic>`) cuando estén disponibles.
- **Precedencia:** en caso de contradicción entre niveles, la regla del nivel más específico prevalece sobre la de niveles superiores.

### Estructura en dos zonas y gobernanza
- Al crear `AGENTS.md` (o un `AGENTS anexo`), se divide en dos secciones H1:
  - **`# Contexto curado` (`explicit`)**: reglas finas, decisiones firmes, preferencias estables o contexto que el usuario quiere proteger frente a ediciones autónomas.
  - **`# Contexto de trabajo` (`free`)**: contexto operativo, vivo o de menor supervisión que los agentes construyen, mantienen y depuran libremente. Cuando el usuario lo revisa, lo valioso puede promocionarse a `# Contexto curado` y lo obsoleto podarse sin riesgo.
- **Destino de escritura (`AGENTS.md` vs. `# Contexto curado`):** `# Contexto de trabajo` es el destino por defecto para cualquier escritura de agentes. Una indicación general de *"escribir/añadir/actualizar algo en `AGENTS.md`"* **no constituye** una orden explícita para modificar `# Contexto curado` —incluso para reglas, decisiones o preferencias—; `# Contexto curado` solo lo edita el usuario o un agente ante orden explícita dirigida a esa zona (o confirmación previa). Esto evita que los agentes bloqueen contexto prematuramente en la zona protegida, donde futuras sesiones no podrían refinarlo ni podarlo de forma autónoma.
- Si alguien personaliza los niveles de autonomía del fichero, elige sus propias cabeceras para delimitar las zonas.
- En el **`AGENTS.md` raíz**, el bloque del propio framework va bajo **`# Framework ContextTree`** (autonomía `explicit`), seguido de **`# Contexto curado`** y **`# Contexto de trabajo`** del nodo raíz. El usuario puede adaptar el framework editando ese bloque directamente (teniéndolo en cuenta al actualizar de versión) o redefiniendo reglas en `# Contexto curado`.
- **Precedencia entre zonas:** ante conflicto entre ambas zonas, prevalece siempre la más estricta (`# Contexto curado`).
- **Iniciativa proactiva y límites de alcance:** construir, refinar y podar proactivamente en `# Contexto de trabajo` (sin esperar petición) cualquier contexto duradero que ahorre repetir explicaciones en futuras sesiones —por ejemplo, sobre el **usuario** (perfil, rol, forma de trabajar), la **organización, negocio o dominio** del topic, el **entorno técnico y herramientas**, o **convenciones, preferencias y trampas conocidas**— sin limitarse a estos ámbitos. Las tareas activas van en `TODO.md` y el historial en `JOURNAL.md`, y no deben incluirse inventarios exhaustivos de `_Input/`, `_Output/` o `_Topics/`.

### Referencias a recursos y `AGENTS.md` de subcarpetas
- **Qué referenciar en `AGENTS.md`:** mencionar únicamente recursos clave que el agente necesite conocer de entrada (utilidades/scripts en `__AI-Workspace/`, ámbitos de `__Wiki/`, documentos troncales en la raíz, `AGENTS anexo` o repos/rutas externas), **excluyendo listados de subtopics en `_Topics/`** (descubribles directamente por nombre, `description` o `ct topics`, salvo dependencias transversales reales).
- **Referencias blandas vs. exactas:** usar **referencias blandas** (temas o ámbitos en abstracto) para conocimiento vivo o carpetas susceptibles de reorganizarse (p. ej. temas en `__Wiki/`), dejando que el agente busque allí; reservar las **referencias exactas** (ruta literal) para puntos de entrada estables o ejecutables (scripts clave en `__AI-Workspace/`, `AGENTS anexo`, repos/rutas externas y documentos troncales fijos).
- **Subcarpetas internas con `AGENTS.md` propio (`__Wiki/`, `__AI-Workspace/` o subcarpetas libres de la raíz):** su `AGENTS.md` interno se reserva únicamente para reglas sobre **cómo organizar o trabajar dentro** de esa carpeta; *qué contiene y cuándo acudir a ella* se indica en el `AGENTS.md` del nodo padre, ya que los agentes no leen el `AGENTS.md` interno de una subcarpeta hasta decidir entrar en ella.

### `AGENTS anexo` (`AGENTS_<slug>.md`)
- Se utilizan para **contexto opcional o procedimientos de tareas concretas** que no necesitan cargarse en todas las sesiones (p. ej. cómo rellenar un formulario recurrente o el checklist de un despliegue puntual). Se crean como ficheros `AGENTS_<slug>.md` en el mismo nodo y se referencian con una línea en `AGENTS.md`.
- Los agentes solo leen estos anexos cuando la tarea lo requiere.
- **Criterio frente a `AGENTS.md` principal:** no extraer contenido a un `AGENTS anexo` únicamente por longitud; si aplica a **todas** las tareas del nodo, permanece en `AGENTS.md`.
- **Diferencia frente a `__Wiki`:** un `AGENTS anexo` son **directrices operativas acotadas para la IA**; `__Wiki` es **conocimiento estructurado compartido** pensado tanto para consulta humana como de agentes.

---

## 5. Tareas activas: `TODO.md`

Cada nodo puede disponer opcionalmente de un fichero **`TODO.md`** de formato abierto para las tareas pendientes activas de ese ámbito (`coordinated`).

- **Mantenerlo limpio:** añadir pendientes, actualizar estado y **borrar las tareas completadas** en lugar de acumularlas; si completar una tarea supone un hito o decisión duradera, registrarlo en `JOURNAL.md`.

---

## 6. Sistema de bitácora: `JOURNAL.md` y `__Journal`

Cada nodo dispone de su propia **bitácora local** (`JOURNAL.md`): en la raíz se registran únicamente cambios globales de ContextTree, y el trabajo concreto se anota en el `JOURNAL.md` de su topic al nivel correspondiente, sin repeticiones entre journals. Así el usuario puede consultar de un vistazo el historial de cualquier topic y los agentes pueden reconstruir cronologías transversales con `ct journal`.

### Ubicación y rotación
- El journal activo vive siempre en la raíz del nodo como **`JOURNAL.md`**.
- La carpeta **`__Journal/`** solo se crea la primera vez que se rota `JOURNAL.md`, y guarda directamente los archivos históricos (sin subcarpeta `Archived/`).
- **Criterio de rotación (por tamaño, no por año):** no se rota por cambio de año si el archivo sigue siendo pequeño. Se rota únicamente al superar **~50 KB** (aproximadamente **800–1000 líneas**).
- **Ejecución autónoma (`free`):** cuando `JOURNAL.md` supera el umbral (o mediante `ct maintain`):
  1. Extraer el bloque de fechas antiguo a `__Journal/YYMMDD-YYMMDD journal.md` (primera y última fecha incluidas en el bloque extraído).
  2. Conservar en `JOURNAL.md` las entradas recientes (por ejemplo, los últimos días o las últimas ~20 entradas) para que el journal activo nunca quede vacío ni pierda el contexto inmediato.

### Formato compacto
Orden cronológico inverso (*prepend* al inicio del fichero: fechas y entradas más recientes arriba, las antiguas abajo). Múltiples entradas de un mismo día se agrupan bajo un único encabezado de fecha:

```markdown
# 2026-12-06
1910 - Incorporado nuevo lote de diagramas en `_Input/`.
1840 - #hito - Entregado informe final de seguridad (`Informe ejecutivo final.pdf`).
1015 - #decision - Elegido enfoque de migración por fases para reducir riesgo en producción.

# 2026-12-02
1620 - #cambio - Creada la estructura inicial del topic de auditoría.
```

- **Fecha:** `# YYYY-MM-DD` (ISO-8601 dentro del fichero para lectura inequívoca y filtros de fecha en el CLI).
- **Entrada:** `HHMM - [#tag1 #tag2 - ]<texto conciso>`.
- **Tags:** opcionales; usar únicamente cuando aporten clasificación útil y consistente (p. ej. `#hito`, `#decision`, `#bloqueo`, `#cambio`).
- **Referencias:** citar rutas relativas inline entre comillas invertidas cuando ayude a localizar entregables clave.

### Iniciativa y criterio de escritura
- **Iniciativa obligatoria del agente (`free`):** el agente debe llevar la iniciativa y escribir en `JOURNAL.md` **de forma autónoma, sin esperar a que el usuario se lo solicite**, cada vez que ocurra un evento significativo.
- **Regla filtro (*test de utilidad diferida*):** antes de anotar, evaluar si **importará recordar esto al retomar el topic dentro de una semana o un mes**.
- **SÍ escribir:**
  1. **Hito o entregable:** se completa, aprueba o envía un entregable relevante, o el topic cambia de fase/estado.
  2. **Cambio estructural o de alcance:** se crea o archiva un subtopic, se reorganiza la estructura del topic o cambian objetivos/requisitos de fondo.
  3. **Decisión de impacto duradero:** elección de enfoque, arquitectura, proveedor, criterio o descarte importante que condiciona trabajo futuro (no ajustes menores fácilmente reversibles).
  4. **Bloqueo real o cambio de rumbo (y su resolución definitiva):** impedimento grave que detiene el avance u obliga a cambiar de estrategia, así como su desbloqueo final.
- **NO escribir:** errores técnicos menores resueltos dentro de la misma depuración, consultas exploratorias sin conclusiones duraderas, retoques menores de formato o iteraciones descartadas.
- **Inmediatez sin ruido:** registrar cada evento significativo al materializarse. Si el trabajo del mismo día continúa sobre el mismo evento o entregable, actualizar o complementar esa entrada en lugar de fragmentarla en micro-entradas paso a paso.

---

## 7. Sistema de conocimiento: `__Wiki`

`__Wiki/` almacena conocimiento estructurado en Markdown de uso compartido entre humano y agentes dentro del ámbito del nodo (`coordinated`):

- **`AGENTS.md` propio (opcional):** únicamente para reglas internas sobre cómo redactar, estructurar y crear contenido nuevo dentro de la wiki.
- **Página principal (`_HOME.md`):** punto de entrada posicionado arriba que enlaza a las secciones y páginas principales de la wiki.
- **Navegabilidad estructurada:** organizar los documentos por temáticas y conectarlos entre sí mediante **hipervínculos relativos**, evitando páginas huérfanas o volcados planos sin índice.

---

## 8. Espacio de la IA (`__AI-Workspace`)

`__AI-Workspace/` es el espacio gestionado de forma autónoma (`free`) por los agentes para scripts, temporales, utilidades internas y memos de trabajo. Su `AGENTS.md` interno (si existe) se reserva únicamente para reglas internas sobre cómo organizar o crear archivos nuevos allí.

### Memos (`__AI-Workspace/memos/`)

Los **memos** son memoria de trabajo temporal (carga **bajo demanda**) para un hilo concreto en curso —investigaciones, depuraciones complejas, diseños abiertos o subtareas cuyo contexto intermedio costaría reconstruir si el chat se interrumpiera— sin abrir un subtopic entero en `_Topics/`.

**Frontera entre elementos de contexto de la IA:**

| | **Transversal (cargado SIEMPRE al entrar al topic)** | **Acotado a 1 tarea/hilo (cargado BAJO DEMANDA)** |
| :--- | :--- | :--- |
| **Estable / reutilizable** | **`AGENTS.md`** *(contexto y reglas del topic)* | **`AGENTS anexo`** (`AGENTS_<slug>.md`) *(procedimientos recurrentes)* |
| **Temporal / en curso** | **`TODO.md`** *(lista breve de pendientes activos)* | **`__AI-Workspace/memos/`** *(memoria de trabajo de ese hilo)* |

- **Regla de corte `AGENTS.md` vs. `memos/`:** si el mes que viene abres este topic para trabajar en *otra* cosa distinta y necesitas que esa información se cargue automáticamente, va en `AGENTS.md` (`# Contexto de trabajo`); si solo sirve al retomar *este* hilo concreto, va en `memos/`. **No va aquí:** contexto duradero (`AGENTS.md`), lista limpia de pendientes (`TODO.md`), hitos cerrados (`JOURNAL.md`) ni entregables para el usuario (`_Output/`).
- **Creación y formato:** un fichero `YYMMDD <nombre>.md` por hilo (con frontmatter `description` de 1 frase). **No crear** para tareas triviales o información fácilmente reconstruible leyendo los ficheros del proyecto; si ya existe un memo sobre el mismo hilo, reutilizarlo.
- **Escritura incremental in-place:** actualizar en el mismo turno en que surja un hallazgo costoso de reconstruir (sin depender de «cierres de sesión»). **Reescribir y condensar** sobre el estado vigente: estado actual, **caminos descartados y por qué**, pistas e hipótesis vivas, esquemas provisionales. No transcribir el chat paso a paso ni volcar logs completos.
- **Descubrimiento y archivado (sin borrado):** `ct context [topic]` lista los memos activos (`nombre — description`) sin cargar su contenido. Al detectar un hilo claramente cerrado o superado, promocionar lo duradero a su destino natural y mover el fichero a `memos/Archived/`; al superar **25 activos**, se archivan los más antiguos manteniendo **15 visibles** (autónomo o vía `ct maintain`).

### CLI core (`ct.py` y `ct.ps1`)
El framework incluye un CLI sin dependencias externas en dos versiones equivalentes (`ct.py` en Python 3 y `ct.ps1` en Windows PowerShell 5.1+), alojado en `<raíz>/__AI-Workspace/` y documentado en el `AGENTS.md` raíz:

| Subcomando | Función |
| :--- | :--- |
| **`context [topic]`** | Imprime la cadena completa de herencia `AGENTS.md` (`raíz → ancestros → topic`, admite nombre parcial priorizando topics activos con respaldo en `Archived/`), muestra el `TODO.md` del nodo objetivo si existe, lista `AGENTS anexo` y memos activos (`__AI-Workspace/memos/`), y avisa de umbrales de mantenimiento. |
| **`topics [topic]`** | Lista los subtopics de la raíz o de un topic junto con la `description` del frontmatter de su `AGENTS.md`. Admite `--recursive`/`-Recursive` (`-r`) para recorrer todo el árbol y `--archived`/`-Archived` para incluir archivados. |
| **`search [query]`** | Búsqueda de contenido por capas y catálogo de metadatos (`description`, `tags`/`keywords`). Capas: `agents`, `wiki`, `root`, `outputs`, `memos`, `input` (`_Input/_INDEX.md`), `input-raw`, `journal`, `workspace`. Por defecto busca en `agents,wiki` e incluye `Archived/` (activos primero; `--not-archived`/`-NotArchived` para excluirlos). Admite `--layers`, `--include`, `--deep` (`agents,wiki,root,outputs,memos,input`), `--all`, `--scope` multi-topic (separado por `,` o repetible), `--tag`, `--meta-only`, `-C`/`--context`, `--max-matches` y `--limit` (20 por defecto, `0` sin límite, informando del total sin truncar). Sin `query`, lista el catálogo de metadatos. |
| **`journal [filtros]`** | Construye un hilo cronológico unificado cruzando todos los `JOURNAL.md`, `__Journal/` y `Archived/` por defecto (`--not-archived`/`-NotArchived` para excluir históricos/archivados), filtrable por días (`--days`/`-Days`), fechas (`--since`/`--until`), subárbol multi-topic (`--scope`), etiqueta (`--tag`), texto (`--query`) y límite (`--limit`). |
| **`check`** | Escanea todo el ContextTree buscando `JOURNAL.md` (> 50 KB / 900 líneas), carpetas `*Output` y `__AI-Workspace/memos/` (> 25 activos), `Archived/` (> 300 elementos planos) y desfases de versión entre CLI y `AGENTS.md` raíz (enlazando a `releases/` para notas de migración). |
| **`maintain [opciones]`** | Rota automáticamente los `JOURNAL.md` que superen el umbral a `__Journal/YYMMDD-YYMMDD journal.md` y archiva los más antiguos de `*Output` y `__AI-Workspace/memos/` dejando los 15 más recientes activos. Admite `--dry-run`/`-DryRun` y `--scope`/`-Scope` multi-topic. |
| **`init <ruta>`** | Inicializa una nueva raíz ContextTree, copia la plantilla `AGENTS.md` (`--lang en\|es`), instala `ct.py`/`ct.ps1` en `__AI-Workspace/` y registra `~/.context-tree.json`. |

*(Orden de resolución de raíz en el CLI: `--root` → autodetección hacia arriba desde el directorio actual o la ubicación del propio script → `~/.context-tree.json` → `CONTEXT_TREE_ROOT`. Esto permite convivir con varias instancias de ContextTree —p. ej. trabajo y personal— en un mismo equipo sin cruzarlas).*

*(En entornos sin capacidad de ejecutar scripts ni acceso al CLI —por ejemplo, agentes web o cloud operando mediante conectores—, el framework sigue aplicando íntegramente: los agentes deben respetar todas sus reglas y convenciones, incluida la carga de la cadena completa de `AGENTS.md`, usando las herramientas disponibles, y omitir únicamente las tareas de mantenimiento automático por umbrales —rotación de `JOURNAL.md` y archivado de carpetas—, reservadas a entornos con capacidad de ejecutar scripts.)*

---

## 9. Ejemplo de árbol de trabajo

```text
ContextTree/
├── __AI-Workspace/
│   ├── AGENTS.md                               # Reglas internas para organizar archivos en __AI-Workspace
│   ├── ct.ps1                                  # CLI core (Windows PowerShell)
│   └── ct.py                                   # CLI core (Python 3)
├── __Journal/
│   └── 250201-260730 journal.md                # Creada tras la primera rotación del journal raíz
├── __Wiki/
│   ├── _HOME.md
│   ├── AGENTS.md
│   └── herramientas/
│       └── comandos-utiles.md
├── _Input/
│   ├── _INDEX.md                               # Índice descriptivo mantenido proactivamente por agentes (free)
│   └── ideas-pendientes.txt
├── _Output/
│   ├── Archived/
│   │   ├── 251018 1420 Resumen libros Q3.md
│   │   └── 251102 1000 Balance anual.md
│   ├── 261104 0915 Comparativa portatiles trabajo.html
│   └── 261128 1830 Guia rapida atajos.md
├── _Topics/
│   ├── _Consultoria/                           # Nivel 1 (ámbito abierto)
│   │   ├── _Topics/
│   │   │   ├── _Plataforma Logistica NordCargo/  # Nivel 2 (proyecto abierto)
│   │   │   │   ├── __Wiki/
│   │   │   │   │   ├── _HOME.md
│   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   └── api-aduanas.md
│   │   │   │   ├── _Input/
│   │   │   │   │   ├── _INDEX.md
│   │   │   │   │   ├── contrato-marco-nordcargo.pdf
│   │   │   │   │   └── actas-reunion-octubre.txt
│   │   │   │   ├── _Output/
│   │   │   │   │   ├── 261002 1105 Resumen reunion kickoff.md
│   │   │   │   │   └── 261014 1640 Matriz riesgos integracion.html
│   │   │   │   ├── _Topics/
│   │   │   │   │   ├── _modulo-tracking/       # Nivel 3 (repositorio externo)
│   │   │   │   │   │   ├── __AI-Workspace/
│   │   │   │   │   │   │   └── memos/
│   │   │   │   │   │   │       └── 261119 debug-latencia-gps.md
│   │   │   │   │   │   ├── _Output/
│   │   │   │   │   │   │   └── 261112 0930 Analisis latencia GPS.html
│   │   │   │   │   │   ├── AGENTS.md           # Referencia al repositorio local externo
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   └── TODO.md
│   │   │   │   │   ├── 261118 OPS-112 Migracion BD/  # Nivel 3 (tarea temporal)
│   │   │   │   │   │   ├── _Input/
│   │   │   │   │   │   │   └── esquema-produccion.sql
│   │   │   │   │   │   ├── _Output/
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
│   │   │       ├── _Input/
│   │   │       │   └── arquitectura-actual-fincore.pdf
│   │   │       ├── _Output/
│   │   │       │   └── 260922 1140 Informe vulnerabilidades.html
│   │   │       ├── AGENTS.md
│   │   │       ├── JOURNAL.md
│   │   │       └── Informe ejecutivo final.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 260301 Reforma Vivienda/                # Nivel 1 (sin subtopics; subcarpetas propias)
│       ├── __Wiki/
│       │   ├── _HOME.md
│       │   ├── AGENTS.md
│       │   └── materiales-y-proveedores.md
│       ├── _Input/
│       │   └── presupuesto-constructora-A.pdf
│       ├── _Output/
│       │   └── 260318 1920 Comparativa presupuestos.html
│       ├── AGENTS.md
│       ├── JOURNAL.md
│       ├── TODO.md
│       ├── Licencias/
│       │   └── Licencia obra menor aprobada.pdf
│       └── Planos/
│           └── Plano distribucion definitivo.pdf
├── AGENTS.md                                   # Reglas del framework y preferencias globales
├── JOURNAL.md                                  # Bitácora global de ContextTree
└── TODO.md                                     # Tareas pendientes globales (opcional)
```
