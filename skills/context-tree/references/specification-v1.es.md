# Especificación del Framework "ContextTree" v1

**Estado:** v1 (especificación concisa y guía inicial)  
**Fecha:** 2026-11-29  
**Idioma:** Español *(edición complementaria a la versión en inglés)*

---

## 1. Propósito y principios

**ContextTree** es un framework de organización de carpetas, convenciones y protocolos diseñado para trabajar de forma sostenida con agentes de IA sobre un **contexto persistente unificado**.

### Objetivos
- **Continuidad frente a sesiones efímeras:** sustituir chats aislados y carpetas desconectadas por conocimiento, historial y directrices persistentes en ficheros planos.
- **Independencia de herramienta (agente-agnóstico):** toda la memoria operativa y el conocimiento viven en archivos estándar (principalmente Markdown), sin depender de la memoria interna de un cliente concreto (Claude Code, Codex, Antigravity, Cursor, etc.).
- **Cambio de hábito:** cristalizar el resultado de las conversaciones en entregables (`_06 Output`), bitácoras (`JOURNAL.md`), directrices (`AGENTS.md`) y conocimiento estructurado (`_02 Wiki` o raíz del topic).

### Principios de ergonomía
1. **Mínimo anidamiento y creación perezosa:** solo se crean las carpetas y archivos que realmente se necesitan en cada nodo. Lo activo queda visible en el primer nivel; lo histórico se retira a carpetas de archivo.
2. **Ordenación natural por nombre:** toda la estructura está pensada para verse ordenada alfabéticamente por nombre (`_NN` para carpetas del framework, `_` para pinear topics abiertos, prefijos `YYYYMMDD` / `YYYYMMDD hhmm` para orden cronológico).
3. **Agnóstico de infraestructura:** la especificación describe únicamente el modelo lógico de ficheros y protocolos. Cualquier particularidad de sincronización en nube, backups o entorno corporativo se documenta aparte como anexo o en el `AGENTS.md` de cada instancia.

---

## 2. Arquitectura fractal: el Nodo (Raíz y Topics)

La **raíz de ContextTree** y cualquier **Topic** comparten exactamente el mismo patrón estructural recursivo. Esto permite trabajar a cualquier escala (desde un ámbito general hasta un subproyecto concreto) con un único conjunto de reglas.

### Estructura de un nodo

```text
<Nodo>/
├── _00 AI-Workspace/    # Espacio de trabajo interno y autónomo de la IA
├── _01 Apps/            # Aplicaciones y utilidades terminadas para el usuario
├── _02 Wiki/            # Conocimiento estructurado compartido humano-IA (Markdown)
├── _03 Journal/         # Históricos rotados de JOURNAL.md (perezosa; sin Archived/)
├── _04 Raw/             # Fuentes originales externas (inmutables)
├── _05 Input/           # Buzón de entrada del usuario hacia la IA
├── _06 Output/          # Salida por defecto de la IA (informes, análisis, borradores)
├── _07 Topics/          # Subtopics recursivos
├── AGENTS.md            # Directrices y contexto del nodo
├── AGENTS_<slug>.md     # Directrices ampliadas opcionales bajo demanda
├── JOURNAL.md           # Bitácora activa del nodo
└── <documentos y subcarpetas propios y estructurados del topic>
```

> **Regla de creación perezosa:** todos los elementos anteriores son opcionales. Un topic sencillo puede tener únicamente `_04 Raw/`, `_06 Output/`, `AGENTS.md` y sus documentos finales; `_03 Journal/` ni siquiera existe hasta que `JOURNAL.md` rota por primera vez.

### Nombres duros vs prefijos blandos
- Los prefijos numéricos (`_00`..`_07`) son **blandos**: separan visualmente las carpetas del framework del contenido propio del topic y dejan el flujo más activo (`_04 Raw` → `_05 Input` → `_06 Output` → `_07 Topics`) abajo, pegado a los documentos del topic, pero pueden adaptarse si una instancia lo prefiere.
- Los nombres base en inglés (**`AI-Workspace`**, **`Apps`**, **`Wiki`**, **`Journal`**, **`Raw`**, **`Input`**, **`Output`**, **`Topics`**) son **especificación dura**. Las búsquedas automatizadas y de agentes deben localizar estas carpetas por su nombre base ignorando cualquier prefijo opcional (`_NN `).

### ¿Subtopic (`_07 Topics`) o subcarpeta en la raíz del topic?
- **Raíz del topic (documentos y subcarpetas libres):** lugar para los documentos definitivos, entregables finales o colecciones estructuradas propias del tema (p. ej. `2026/Trimestre 1/` dentro de `_Fotos`, o `Canciones/Faciles/` dentro de `_Aprender Piano`). Su organización interna es totalmente libre y específica del tema.
- **Subtopic en `_07 Topics`:** se crea únicamente cuando una iniciativa dentro del topic necesita su propio ciclo de vida y heredar la estructura del framework (`_04 Raw`, `_06 Output`, `JOURNAL.md`, `AGENTS.md`, etc.).

### Contenido interno vs recursos externos
Un topic puede alojar sus archivos directamente o actuar como **capa de contexto** sobre contenido situado fuera de ContextTree (por ejemplo, repositorios de código o bibliotecas pesadas de fotos/vídeos). En ese caso, el `AGENTS.md` del topic referencia las rutas o ubicaciones externas correspondientes.

---

## 3. Convenciones de nomenclatura, formato y archivado

| Elemento | Formato de nombre | Ejemplo |
| :--- | :--- | :--- |
| **Carpeta raíz** | Libre y singular | `ContextTree`, `My-ContextTree` |
| **Carpetas del framework** | `_[NN] <Nombre>` | `_06 Output`, `_07 Topics` |
| **Topic abierto (pineado)** | `_<Nombre corto>` o `_[<ID>] <Nombre corto>` | `_Consultoria` |
| **Topic temporal** | `YYYYMMDD [<ID>] <Nombre corto>` | `20261118 OPS-112 Migracion BD` |
| **Archivos en `_06 Output`** | `YYYYMMDD hhmm <nombre corto>.<ext>` | `20261128 1913 Informe arquitectura.md` |
| **Directrices del nodo** | `AGENTS.md` | `AGENTS.md` |
| **Directrices ampliadas** | `AGENTS_<slug-minusculas-guiones>.md` | `AGENTS_checklist-despliegue.md` |
| **Bitácora activa** | `JOURNAL.md` | `JOURNAL.md` |
| **Bitácora rotada** | `YYYYMMDD-YYYYMMDD journal.md` | `20250312-20260415 journal.md` |
| **Carpetas en `_01 Apps`** | `<nombre-en-minusculas-con-guiones>` | `simulador-tarifas/` |

### Formato por defecto de documentos (regla blanda)
- Por defecto, los documentos generados serán **Markdown (`.md`)**, o **HTML autocontenido (`.html`)** cuando se necesiten gráficas, esquemas o elementos visuales/interactivos para los que Markdown no resulte suficiente.
- Es una **regla blanda**: cualquier instancia o topic puede sobrescribirla en su `AGENTS.md` según el tipo de trabajo.

### Ciclo de vida de los Topics
- **Pinear / despinear:** añadir `_` fija un topic abierto arriba en la ordenación alfabética. Un topic puede cambiar de estado (ganar o perder `_` y fecha) según evolucione.
- **Cierre y archivado:** al cerrar un topic temporal se mueve a `_07 Topics/Archived/`. Si se cierra un topic que era abierto (pineado), se le quita `_`, se le **debe** anteponer fecha `YYYYMMDD` y se archiva igualmente en `_07 Topics/Archived/`.

### Sistema de archivado (`Archived/` y `Archived/YYYY/`)
- Aplica a carpetas acumulativas: `_04 Raw`, `_06 Output`, `_07 Topics` (no aplica a `_03 Journal`, que almacena directamente sus ficheros históricos sin subcarpeta `Archived/`).
- **Regla plana por defecto:** los elementos archivados se mueven directamente a `Archived/`.
- **Subcarpetas anuales solo bajo volumen alto:** únicamente cuando una carpeta `Archived/` supera los **300 elementos**, se suborganiza por año en `Archived/YYYY/` (según el prefijo `YYYYMMDD` del nombre; en `_04 Raw`, donde se conservan los nombres originales, según año de creación/modificación o criterio del topic).
- **Límite activo en `_06 Output`:** se establece un umbral de **50 archivos activos** en la raíz de `_06 Output`. Al superarlo, se archivan los más antiguos en `_06 Output/Archived/` manteniendo visibles los ~20–25 más recientes.
- **Iniciativa de mantenimiento:** los agentes deben ejecutar la rotación de `JOURNAL.md` y el archivado de `_06 Output` (u otras carpetas acumulativas aplicables) de forma autónoma cuando detecten que han superado sus umbrales de crecimiento.

---

## 4. Sistema de directrices: `AGENTS.md`

`AGENTS.md` actúa como contrato vivo de contexto y reglas para los agentes en cada nodo.

### Herencia de contexto
- Al trabajar en un topic, el agente debe cargar **toda la cadena de herencia de `AGENTS.md`**, desde la raíz de ContextTree hasta el topic actual (orden: raíz → ancestros → topic actual).
- **Precedencia:** en caso de contradicción entre niveles, la regla del nivel más específico prevalece sobre la de niveles superiores (salvo restricciones explícitas de alcance global).
- **Advertencia sobre el `AGENTS.md` raíz:** se carga en todas las sesiones. Debe contener las reglas suficientes y claras para el trabajo diario, evitando tanto ser demasiado escueto (pierde efectividad) como acumular ruido o instrucciones de nicho.

### Gobernanza y mantenimiento autónomo
- Los agentes actualizan los `AGENTS.md` de forma autónoma conforme reciben nuevas preferencias del usuario o detectan patrones claramente recurrentes dentro del ámbito del topic.
- **Cautela proporcional al nivel:** cuanto más arriba en la jerarquía esté el `AGENTS.md` (más cerca de la raíz), mayor cuidado debe tener el agente antes de añadir o modificar reglas.
- **Ámbito general del topic (evitar sobre-inferencia):** solo se registran reglas generales aplicables al topic en el tiempo, nunca detalles efímeros de una tarea puntual. Las directrices ya establecidas no deben alterarse ni eliminarse sin cambios solicitados por el usuario o una razón clara y coherente con nuevas instrucciones.

### Directrices ampliadas (`AGENTS_<slug>.md`)
- Se utilizan para **contexto opcional o procedimientos de tareas concretas** que no necesitan cargarse en todas las sesiones (p. ej. cómo rellenar un formulario recurrente o el checklist de un despliegue puntual). Se crean como ficheros adjuntos `AGENTS_<slug>.md` en el mismo nodo y se referencian con una línea en `AGENTS.md`.
- Los agentes solo leen estos adjuntos cuando la tarea lo requiere.
- **Criterio frente a `AGENTS.md` principal:** no se debe extraer contenido a un adjunto únicamente por su longitud. Si una directriz o bloque de reglas debe aplicarse a **todas** las tareas del nodo (como las reglas generales del framework en la raíz), debe permanecer en el `AGENTS.md` principal aunque ocupe más espacio.
- **Diferencia frente a `_02 Wiki`:** `AGENTS_<slug>.md` son **directrices operativas acotadas para la IA**; `_02 Wiki` es **conocimiento estructurado compartido** pensado tanto para consulta humana como de agentes.

---

## 5. Sistema de bitácora: `JOURNAL.md` y `_03 Journal`

Cada nodo topic dispone de su propia **bitácora local** (`JOURNAL.md`): en la raíz se registran únicamente cambios globales de ContextTree, y el trabajo concreto se anota en el `JOURNAL.md` de su topic, al nivel correspondiente; por lo tanto, cada entrada solo se anota en un journal, sin repeticiones. Así el usuario puede consultar de un vistazo el historial de cualquier topic y los agentes pueden reconstruir cronologías transversales buscando en todos los `JOURNAL.md` y `_03 Journal/`.

### Ubicación y rotación
- El journal activo vive siempre en la raíz del nodo como **`JOURNAL.md`**.
- La carpeta **`_03 Journal/`** solo se crea la primera vez que se rota `JOURNAL.md`, y guarda directamente los archivos históricos (sin subcarpeta `Archived/`).
- **Criterio de rotación (por tamaño, no por año):** no se rota por cambio de año si el archivo sigue siendo pequeño. Se rota únicamente al superar **~50 KB** (aproximadamente **800–1000 líneas**).
- **Ejecución autónoma:** el agente debe detectar cuando `JOURNAL.md` supera este umbral y ejecutar la rotación de forma autónoma:
  1. Extraer el bloque de fechas antiguo a `_03 Journal/YYYYMMDD-YYYYMMDD journal.md` (primera y última fecha incluidas en el bloque extraído).
  2. Conservar en `JOURNAL.md` las entradas recientes (por ejemplo, los últimos días o las últimas ~20 entradas) para que el journal activo nunca quede vacío ni pierda el contexto inmediato.

### Formato compacto
Orden cronológico natural (*append* al final del fichero). Múltiples entradas de un mismo día se agrupan bajo un único encabezado de fecha:

```markdown
# 2026-11-28
1015 - #decision - Elegido enfoque de migración por fases para reducir riesgo en producción.
1840 - #hito - Entregado informe final de seguridad (`Informe ejecutivo final.pdf`).
1910 - Incorporado nuevo lote de diagramas en `_04 Raw/`.
```

- **Fecha:** `# YYYY-MM-DD`.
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
  4. **Bloqueo real o cambio de rumbo (y su resolución definitiva):** impedimento grave que detiene el avance (dependencia externa, limitación estructural) u obliga a cambiar de estrategia, así como su desbloqueo final.
- **NO escribir:**
  - Errores técnicos menores o incidencias rutinarias resueltas dentro de la misma depuración.
  - Consultas exploratorias sin conclusiones duraderas.
  - Retoques menores de formato, erratas o iteraciones intermedias descartadas.
- **Inmediatez sin ruido:** registrar cada evento significativo en el momento en que se materializa (sin esperar a un supuesto cierre de sesión que puede no producirse de forma explícita). Si el trabajo del mismo día continúa sobre el mismo evento o entregable, actualizar o complementar esa entrada en lugar de fragmentarla en micro-entradas paso a paso.

---

## 6. Sistema de conocimiento: `_02 Wiki`

`_02 Wiki/` almacena conocimiento estructurado en Markdown de uso compartido entre humano y agentes dentro del ámbito del nodo.

- **Mantenimiento bajo petición:** los agentes solo crean o actualizan documentación en `_02 Wiki/` cuando el usuario lo solicita (para evitar documentar información trivial sin control).
- **Criterios estructurales por defecto** *(sobrescribibles por el usuario en `AGENTS.md`)*:
  - **`AGENTS.md` propio:** pensado únicamente para reglas internas sobre cómo redactar, estructurar y crear contenido nuevo dentro de la wiki.
  - **Índice principal (`INDEX.md`):** punto de entrada que enlaza a las secciones y páginas principales de la wiki.
  - **Navegabilidad estructurada:** los documentos deben organizarse por temáticas y conectarse entre sí mediante **hipervínculos relativos**, evitando páginas huérfanas o volcados planos sin índice.

---

## 7. Espacio de la IA (`_00 AI-Workspace`) y CLI core del framework

`_00 AI-Workspace/` es el espacio gestionado de forma autónoma por los agentes para scripts, temporales y utilidades internas.

- **Regla de visibilidad (igual mecánica que `_02 Wiki`):** toda utilidad importante y estable disponible en `_00 AI-Workspace/` debe anunciarse y documentarse en el **`AGENTS.md` del nodo padre** para que cualquier agente la conozca desde el inicio. El `AGENTS.md` interno dentro de `_00 AI-Workspace/` se reserva únicamente para reglas internas sobre cómo organizar o crear archivos nuevos allí.

### CLI core (`ct.py` y `ct.ps1`)
El framework incluye un CLI sin dependencias externas en dos versiones equivalentes (`ct.py` en Python 3 y `ct.ps1` en Windows PowerShell 5.1+), alojado en `<raíz>/_00 AI-Workspace/` y documentado en el `AGENTS.md` raíz:

| Subcomando | Función |
| :--- | :--- |
| **`context [topic]`** | Imprime la cadena completa de herencia `AGENTS.md` (`raíz → ancestros → topic`, admite nombre parcial), lista adjuntos `AGENTS_<slug>.md` disponibles bajo demanda y avisa de umbrales de mantenimiento. |
| **`journal [filtros]`** | Construye un hilo cronológico unificado cruzando todos los `JOURNAL.md` (y `_03 Journal/` con `--archived`/`-Archived`), filtrable por días (`--days`/`-Days`), fechas (`--since`/`--until`), subárbol (`--scope`), etiqueta (`--tag`), texto (`--query`) y límite (`--limit`). |
| **`check`** | Escanea todo el ContextTree buscando `JOURNAL.md` (> 50 KB / 900 líneas), carpetas `*Output` (> 50 archivos activos) y `Archived/` (> 300 elementos planos). |
| **`init <ruta>`** | Inicializa una nueva raíz ContextTree, copia la plantilla `AGENTS.md` (`--lang en\|es`), instala `ct.py`/`ct.ps1` en `_00 AI-Workspace/` y registra `~/.context-tree.json`. |

*(El framework sigue funcionando al 100 % en texto plano sin ejecutar scripts; el CLI acelera y vuelve deterministas las tareas repetitivas de los agentes).*

---

## 8. Matriz de autonomía de los agentes

| Elemento | Rol | Autonomía del agente |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Contexto, directrices y utilidades clave del nodo (herencia completa raíz → topic) | Autónomo para añadir/refinar reglas generales recurrentes; mayor cautela cuanto más cerca de la raíz; no alterar directrices consolidadas sin motivo ni solicitud del usuario. |
| **`AGENTS_<slug>.md`** | Directrices operativas detalladas bajo demanda | Lectura cuando la tarea lo requiere; misma gobernanza que `AGENTS.md`. |
| **`JOURNAL.md` / `_03 Journal`** | Bitácora cronológica del nodo | **Autónomo por iniciativa propia** (sin petición del usuario) aplicando el criterio de relevancia; rota automáticamente al superar ~50 KB. |
| **`_00 AI-Workspace`** | Scripts, herramientas y temporales de la IA | Gestión totalmente autónoma de la IA (su `AGENTS.md` interno solo regula organización/creación dentro de la carpeta; las utilidades importantes van en el `AGENTS.md` padre). |
| **`_01 Apps`** | Aplicaciones terminadas para el usuario | Bajo petición del usuario (solo productos terminados; en desarrollo viven en un topic). |
| **`_02 Wiki`** | Conocimiento estructurado compartido humano-IA | **Estrictamente bajo petición del usuario.** |
| **`_04 Raw`** | Fuentes originales externas (histórico literal) | **Estrictamente solo lectura** (nunca modificar, renombrar ni borrar). |
| **`_05 Input`** | Buzón de entrada usuario → IA | Lectura libre; mover o procesar archivos solo cuando el usuario lo pida o esté definido en `AGENTS.md`. |
| **`_06 Output`** | Salida por defecto de la IA (`YYYYMMDD hhmm <nombre>.<ext>`) | Escritura libre por defecto; archivar automáticamente en `Archived/` al superar 50 archivos (`Archived/YYYY/` si supera 300 archivados). |
| **`_07 Topics`** | Subtopics recursivos | Crear, renombrar o archivar bajo petición o consenso del usuario. |
| **Raíz del topic** | Documentos y subcarpetas estructurados del topic | Solo crear, editar o reorganizar con consenso del usuario. |

---

## 9. Ejemplo de árbol de trabajo

```text
ContextTree/
├── _00 AI-Workspace/
│   ├── AGENTS.md                               # Reglas internas para organizar archivos en _00 AI-Workspace
│   ├── ct.ps1                                  # CLI core (Windows PowerShell)
│   └── ct.py                                   # CLI core (Python 3)
├── _01 Apps/
│   └── conversor-facturas/
│       └── app.py
├── _02 Wiki/
│   ├── AGENTS.md
│   ├── INDEX.md
│   ├── guia-context-tree.md
│   └── herramientas/
│       └── comandos-utiles.md
├── _03 Journal/
│   └── 20250201-20260730 journal.md            # Creada tras la primera rotación del journal raíz
├── _05 Input/
│   └── ideas-pendientes.txt
├── _06 Output/
│   ├── Archived/
│   │   ├── 20251018 1420 Resumen libros Q3.md
│   │   └── 20251102 1000 Balance anual.md
│   ├── 20261104 0915 Comparativa portatiles trabajo.html
│   ├── 20261119 1940 Borrador correo renovacion dominio.md
│   └── 20261128 1830 Guia rapida atajos.md
├── _07 Topics/
│   ├── _Consultoria/                           # Topic 1.1 (ámbito abierto)
│   │   ├── _07 Topics/
│   │   │   ├── _Plataforma Logistica NordCargo/           # Topic 1.1.1 (proyecto abierto)
│   │   │   │   ├── _01 Apps/
│   │   │   │   │   └── simulador-tarifas/
│   │   │   │   │       └── index.html
│   │   │   │   ├── _02 Wiki/
│   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   ├── INDEX.md
│   │   │   │   │   ├── dominio-logistico.md
│   │   │   │   │   └── integraciones/
│   │   │   │   │       └── api-aduanas.md
│   │   │   │   ├── _04 Raw/
│   │   │   │   │   └── contrato-marco-nordcargo.pdf
│   │   │   │   ├── _05 Input/
│   │   │   │   │   └── actas-reunion-octubre.txt
│   │   │   │   ├── _06 Output/
│   │   │   │   │   ├── 20261002 1105 Resumen reunion kickoff.md
│   │   │   │   │   ├── 20261005 1715 Roadmap Q4.md
│   │   │   │   │   ├── 20261014 1640 Matriz riesgos integracion.html
│   │   │   │   │   └── 20261028 0950 Propuesta SLA soporte.md
│   │   │   │   ├── _07 Topics/
│   │   │   │   │   ├── _modulo-tracking/                  # Topic 1.1.1.1 (código externo)
│   │   │   │   │   │   ├── _06 Output/
│   │   │   │   │   │   │   ├── 20261108 1310 Traza cuellos de botella.md
│   │   │   │   │   │   │   └── 20261112 0930 Analisis latencia GPS.html
│   │   │   │   │   │   ├── AGENTS.md                      # Referencia al repositorio local externo
│   │   │   │   │   │   └── JOURNAL.md
│   │   │   │   │   ├── 20261118 OPS-112 Migracion BD/     # Topic 1.1.1.2 (tarea temporal)
│   │   │   │   │   │   ├── _04 Raw/
│   │   │   │   │   │   │   └── esquema-produccion.sql
│   │   │   │   │   │   ├── _05 Input/
│   │   │   │   │   │   │   └── ventana-mantenimiento.txt
│   │   │   │   │   │   ├── _06 Output/
│   │   │   │   │   │   │   ├── 20261118 1220 Impacto tablas grandes.md
│   │   │   │   │   │   │   ├── 20261119 1045 Estimacion tiempos corte.html
│   │   │   │   │   │   │   └── 20261119 1605 Plan rollback.md
│   │   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   │   ├── AGENTS_checklist-despliegue.md
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   └── Procedimiento migracion v2.md
│   │   │   │   │   └── Archived/
│   │   │   │   │       └── 20260410 PoC Motor Rutas/
│   │   │   │   │           ├── AGENTS.md
│   │   │   │   │           └── 20260428 Conclusiones PoC.md
│   │   │   │   ├── AGENTS.md
│   │   │   │   └── JOURNAL.md
│   │   │   └── 20260915 Auditoria Seguridad FinCore/      # Topic 1.1.2 (proyecto temporal)
│   │   │       ├── _04 Raw/
│   │   │       │   └── arquitectura-actual-fincore.pdf
│   │   │       ├── _06 Output/
│   │   │       │   ├── 20260916 1015 Notas revision arquitectura.md
│   │   │       │   ├── 20260919 1730 Listado hallazgos preliminar.md
│   │   │       │   └── 20260922 1140 Informe vulnerabilidades.html
│   │   │       ├── AGENTS.md
│   │   │       ├── JOURNAL.md
│   │   │       └── Informe ejecutivo final.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 20260301 Reforma Vivienda/              # Topic 1.2 (sin subtopics; usa subcarpetas propias)
│       ├── _02 Wiki/
│       │   ├── AGENTS.md
│       │   ├── INDEX.md
│       │   └── materiales-y-proveedores.md
│       ├── _04 Raw/
│       │   ├── presupuesto-constructora-A.pdf
│       │   └── presupuesto-constructora-B.pdf
│       ├── _05 Input/
│       │   └── notas-visita-arquitecto.txt
│       ├── _06 Output/
│       │   ├── 20260308 1810 Dudas para constructora A.md
│       │   ├── 20260318 1920 Comparativa presupuestos.html
│       │   └── 20260325 2015 Cronograma estimado obra.md
│       ├── AGENTS.md
│       ├── JOURNAL.md
│       ├── Licencias/
│       │   └── Licencia obra menor aprobada.pdf
│       └── Planos/
│           └── Plano distribucion definitivo.pdf
├── AGENTS.md                                   # Directrices globales y mapa principal
└── JOURNAL.md                                  # Bitácora global de ContextTree
```

---

## 10. Evolución prevista (fuera de alcance en v1)

- **Guía extendida para humanos:** edición más didáctica y detallada pensada para personas que se acercan por primera vez al framework (esta v1 prioriza la concisión operativa para agentes y usuarios ya familiarizados).
- **Anexos de infraestructura** (sincronización en nube, uso multi-equipo, entornos corporativos).
