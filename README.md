# Sistema Inteligente de Limpieza, Cuarentena y Recuperación de Archivos en GNU/Linux

> **Estado actual del proyecto:** Fase de Concepción, Diseño y Preparación del Entorno Colaborativo (Metodología CDIO).  
> **Aviso importante para el equipo:** Los cuatro scripts de módulos (`01_preparacion_entorno.sh` a `04_automatizacion_cron.sh`) contienen las **especificaciones técnicas, requisitos, criterios de aceptación y guías de investigación**, pero **no contienen la implementación funcional resuelta**. Cada integrante es responsable de investigar, programar, probar y validar su módulo asignado. El único script funcional entregado desde el inicio es `avance.sh`, diseñado para auditar el progreso individual y grupal.

---

## 1. Descripción General

El presente proyecto académico consiste en el diseño y construcción modular de un sistema inteligente de gestión de archivos prescindibles para estaciones de trabajo **GNU/Linux**, orientado específicamente a entornos de **diseño gráfico, animación y producción digital**.

En lugar de recurrir a eliminaciones destructivas e irreversibles mediante comandos como `rm -rf`, este sistema propone una arquitectura de **limpieza segura en tres etapas**:
1. **Escaneo y simulación preventiva (*Dry-run*):** Identificación de archivos candidatos según criterios configurables de antigüedad (`mtime`) y ubicación, respetando una lista estricta de extensiones creativas protegidas y directorios excluidos, sin modificar ningún archivo.
2. **Aislamiento reversible en cuarentena:** Traslado seguro de los archivos aprobados hacia un depósito local protegido (`~/.papelera_segura/`), registrando sus metadatos completos (identificador único, ruta original, fecha de ingreso, permisos octales y hash SHA-256) en un manifiesto transaccional para permitir su restauración exacta.
3. **Purga definitiva automatizada:** Revisión periódica mediante tareas programadas (`cron`) para eliminar únicamente aquellos elementos dentro de la cuarentena que hayan superado el periodo de retención configurado (por defecto, 15 o 30 días desde la fecha de aislamiento).

---

## 2. Problema que se Pretende Resolver y Justificación

### 2.1. Problemática
En estaciones de trabajo dedicadas a la producción gráfica y audiovisual (modelado 3D en Blender, ilustración en Krita o Inkscape, edición en GIMP, composición digital), el almacenamiento local se satura rápidamente debido a la acumulación de cachés de aplicaciones (`~/.cache`), descargas antiguas (`~/Downloads`), previsualizaciones temporales y secuencias de *renders* intermedios. Cuando el disco alcanza niveles críticos de ocupación, los usuarios suelen ejecutar borrados manuales apresurados o scripts de limpieza agresivos que destruyen por accidente activos editables valiosos (`.blend`, `.kra`, `.svg`, `.psd`, `.ai`, `.png`, `.xcf`) o rompen repositorios de proyectos (`.git`).

### 2.2. Justificación Técnica y Académica
- **Seguridad operativa:** Introduce una capa intermedia de aislamiento reversible con trazabilidad completa antes de cualquier eliminación física.
- **Aprendizaje práctico de GNU/Linux:** Permite aplicar conceptos esenciales de administración de sistemas operativos Linux (inodos, tiempos POSIX `mtime`/`atime`/`ctime`, permisos octales, redirección de flujos, expresiones regulares, manejo de señales con `trap`, procesamiento seguro de nombres con espacios mediante delimitadores nulos `\0` y automatización con `cron`).
- **Trabajo colaborativo estructurado:** Establece contratos de interfaz claros entre cuatro módulos independientes desarrollados en GitHub Codespaces e integrados finalmente en una máquina virtual GNU/Linux sobre VMware Workstation.

---

## 3. Objetivos del Proyecto

### 3.1. Objetivo General
Diseñar e implementar de forma colaborativa un sistema modular en GNU/Linux y Bash Scripting que permita identificar archivos prescindibles mediante simulación previa (*Dry-run*), aislarlos en una zona de cuarentena con registro de metadatos para su recuperación íntegra y automatizar su purga definitiva tras un periodo de retención configurable, protegiendo en todo momento los activos de diseño gráfico y la estabilidad del sistema.

### 3.2. Objetivos Específicos
1. **Estandarizar el entorno operativo y la configuración centralizada** (Módulo 01), creando con permisos restrictivos (`0700`) la estructura de cuarentena, bitácoras, manifiesto y variables compartidas.
2. **Desarrollar un motor de análisis y simulación no destructiva (*Dry-run*)** (Módulo 02) que recorra rutas configuradas aplicando filtros de antigüedad y exclusiones de seguridad para reportar el espacio potencialmente recuperable.
3. **Construir un mecanismo transaccional de aislamiento y restauración** (Módulo 03) capaz de trasladar archivos a cuarentena evitando colisiones de nombres, preservar permisos y restituir archivos a su ruta original resolviendo conflictos.
4. **Configurar la automatización del mantenimiento y la política de retención** (Módulo 04) mediante `cron`, garantizando que la purga opere exclusivamente sobre archivos vencidos dentro de la cuarentena y manteniendo registros históricos.

---

## 4. Funcionamiento del Sistema y Diagrama de Flujo

El sistema opera bajo un flujo secuencial de tres etapas principales más un flujo transversal de restauración bajo demanda:

```mermaid
flowchart TD
    A[Inicio / Configuración en ~/.papelera_segura/config/limpieza.conf] --> B[Módulo 01: 01_preparacion_entorno.sh]
    B -->|Verifica dependencias, permisos 0700 y crea manifiesto| C[Módulo 02: 02_analisis_dryrun.sh]
    C -->|Escanea rutas permitidas y filtra por mtime| D{¿Archivo protegido o excluido?}
    D -->|Sí: .blend, .kra, .svg, .psd, .ai, .png, .xcf, .git, symlink| E[Omitir archivo y registrar exclusión]
    D -->|No: Candidato válido| F[Agregar a lista de candidatos y sumar bytes]
    E --> G[Generar Reporte Dry-Run sin modificar el disco]
    F --> G
    G --> H{¿Usuario confirma envío a cuarentena?}
    H -->|No| I[Fin de operación segura: 0 cambios]
    H -->|Sí| J[Módulo 03: 03_cuarentena_restauracion.sh --aislar]
    J -->|Asigna ID único, mueve archivo y registra en cuarentena.tsv| K[(Zona de Cuarentena ~/.papelera_segura/aislados/YYYY-MM-DD/)]
    K -->|Solicitud del usuario: --restaurar ID| L[Verificar hash/permisos y restituir a ruta original sin sobrescribir]
    K -->|Tarea periódica Cron: Módulo 04| M[04_automatizacion_cron.sh --purgar]
    M --> N{¿Días en cuarentena > RETENCION_DIAS?}
    N -->|No| O[Conservar en cuarentena]
    N -->|Sí y estado == AISLADO| P[Eliminar archivo físico dentro de cuarentena y actualizar estado a PURGADO]
```

---

## 5. Arquitectura Modular y Descripción de los Archivos

El repositorio mantiene una **estructura plana de seis archivos en la raíz** para simplificar el trabajo en GitHub Codespaces y la integración en VMware:

```text
limpieza-inteligente-linux/
├── README.md                        # Manual central del proyecto y guía de trabajo colaborativo
├── 01_preparacion_entorno.sh        # Especificación técnica y plantilla de desarrollo del Módulo 01
├── 02_analisis_dryrun.sh            # Especificación técnica y plantilla de desarrollo del Módulo 02
├── 03_cuarentena_restauracion.sh    # Especificación técnica y plantilla de desarrollo del Módulo 03
├── 04_automatizacion_cron.sh        # Especificación técnica y plantilla de desarrollo del Módulo 04
└── avance.sh                        # Herramienta funcional de auditoría y seguimiento de progreso
```

### 5.1. Resumen de los Cuatro Módulos de Limpieza y la Herramienta de Seguimiento

| Archivo | Módulo | Propósito Principal | Estado Inicial |
| :--- | :--- | :--- | :--- |
| `01_preparacion_entorno.sh` | **Módulo 01: Preparación del entorno** | Crea `~/.papelera_segura/` (`0700`), subdirectorios (`aislados`, `manifiesto`, `logs`, `config`), archivo `limpieza.conf`, valida dependencias (`find`, `stat`, `sha256sum`, `awk`, `flock`) y genera el entorno sintético de pruebas. | Plantilla con especificaciones (0 % implementado) |
| `02_analisis_dryrun.sh` | **Módulo 02: Análisis y Dry-run** | Recorre directorios configurados sin seguir enlaces simbólicos (`-P`), aplica filtros de antigüedad (`mtime`), excluye extensiones protegidas (case-insensitive) y directorios críticos (`.git`), calcula tamaños y emite el reporte de simulación y la lista de candidatos. | Plantilla con especificaciones (0 % implementado) |
| `03_cuarentena_restauracion.sh` | **Módulo 03: Cuarentena y restauración** | Aísla archivos aprobados renombrándolos internamente con prefijo `ID_UNICO`, registra metadatos en `cuarentena.tsv`, lista archivos aislados y restaura archivos recreando directorios faltantes y evitando sobrescrituras. | Plantilla con especificaciones (0 % implementado) |
| `04_automatizacion_cron.sh` | **Módulo 04: Automatización y mantenimiento** | Gestiona la tarea periódica en `crontab` del usuario, evalúa el tiempo de permanencia en cuarentena (`FECHA_AISLAMIENTO_EPOCH`), ejecuta la purga simulada o real dentro de la cuarentena, rota logs y envía notificaciones opcionales (`notify-send`). | Plantilla con especificaciones (0 % implementado) |
| `avance.sh` | **Coordinación y Seguimiento** | Script **100 % funcional** que evalúa los criterios de cada módulo (estados Pendiente, En desarrollo, Implementado, Validado), ejecuta el protocolo `--verificar` en un entorno temporal seguro y verifica la sincronización con Git. | Funcional desde el inicio |

---

## 6. Contrato de Integración entre Módulos

Para que los cuatro módulos funcionen de manera integrada sin exigir que todos escriban el mismo código interno, todo el equipo debe respetar las siguientes convenciones:

### 6.1. Variables de Configuración Compartidas (`limpieza.conf`)
El Módulo 01 generará el archivo `~/.papelera_segura/config/limpieza.conf` (o dentro de `$CUARENTENA_BASE` durante pruebas) con las siguientes variables estándar que los Módulos 02, 03 y 04 cargarán mediante `source`:

```bash
# Directorio base del sistema de cuarentena
CUARENTENA_BASE="${CUARENTENA_BASE:-$HOME/.papelera_segura}"
DIR_AISLADOS="$CUARENTENA_BASE/aislados"
ARCHIVO_MANIFIESTO="$CUARENTENA_BASE/manifiesto/cuarentena.tsv"
ARCHIVO_LOG="$CUARENTENA_BASE/logs/operaciones.log"
ULTIMO_REPORTE_CANDIDATOS="$CUARENTENA_BASE/manifiesto/ultimos_candidatos.tsv"

# Directorios objetivo de escaneo (separados por dos puntos)
RUTAS_ESCANEO="$HOME/Downloads:$HOME/.cache"

# Umbrales de antigüedad (en días desde última modificación mtime)
DIAS_DESCARGAS=30
DIAS_CACHE=15
DIAS_TEMPORALES=7

# Política de retención en cuarentena antes de purga definitiva (en días)
RETENCION_CUARENTENA_DIAS=30
PURGA_HABILITADA="false" # Por seguridad inicia desactivada hasta que el usuario la active

# Extensiones protegidas por defecto (comparación insensible a mayúsculas/minúsculas)
EXTENSIONES_PROTEGIDAS="blend|kra|svg|psd|ai|png|xcf"

# Directorios excluidos siempre
DIRECTORIOS_EXCLUIDOS=".git|.svn|node_modules|.papelera_segura"
```

### 6.2. Formato Estándar del Manifiesto (`cuarentena.tsv`)
El archivo `cuarentena.tsv` es una tabla de texto plano separada por tabuladores (`\t`) con **10 columnas exactas**:

| Columna | Nombre del Campo | Ejemplo | Descripción |
| :---: | :--- | :--- | :--- |
| 1 | `ID_UNICO` | `Q-20261101-170238-a1b2` | Identificador único del registro |
| 2 | `FECHA_AISLAMIENTO_EPOCH` | `1793570558` | Segundos Unix al momento de entrar en cuarentena (usado por Módulo 04 para calcular retención) |
| 3 | `FECHA_AISLAMIENTO_ISO` | `2026-11-01T17:02:38` | Fecha legible en formato ISO-8601 |
| 4 | `ESTADO` | `AISLADO` | Valores permitidos: `AISLADO`, `RESTAURADO`, `PURGADO` |
| 5 | `TAMANO_BYTES` | `10485760` | Tamaño exacto del archivo en bytes |
| 6 | `PERMISOS_OCTAL` | `0644` | Permisos POSIX originales en formato octal (`stat -c "%a"`) |
| 7 | `MTIME_ORIGINAL_EPOCH` | `1789000000` | Fecha de modificación original del archivo antes de aislarlo |
| 8 | `HASH_SHA256` | `e3b0c44298fc1c149a...` | Resumen SHA-256 para comprobar integridad al restaurar |
| 9 | `RUTA_CUARENTENA` | `/home/user/.papelera_segura/aislados/2026-11-01/Q-20261101-170238-a1b2__render_temp.exr` | Ubicación física dentro de la cuarentena |
| 10 | `RUTA_ORIGINAL` | `/home/user/Downloads/escena 01/render_temp.exr` | Ruta absoluta original para restauración |

### 6.3. Formato de Bitácora (`operaciones.log`) y Códigos de Salida
- **Formato de línea en `operaciones.log`:** `[YYYY-MM-DD HH:MM:SS] [NIVEL] [MODULO] Mensaje descriptivo` (donde `NIVEL` es `INFO`, `WARN`, `ERROR` o `SECURITY`).
- **Códigos de salida (`exit codes`) estándar:**
  - `0`: Operación completada con éxito.
  - `1`: Error general de ejecución o parámetros inválidos.
  - `2`: Operación bloqueada por política de seguridad (ej. intento de ejecutar como `root`, ruta fuera de rango, colisión de restauración).
  - `3`: Dependencia faltante o entorno no inicializado (requiere ejecutar primero el Módulo 01).

---

## 7. Distribución de Responsabilidades del Equipo

La siguiente tabla define la asignación modular del proyecto. Los nombres de los integrantes se completarán conforme a la conformación oficial del grupo:

| Módulo | Responsable Asignado | Archivo Entregable | Rol en la Integración |
| :--- | :--- | :--- | :--- |
| **Coordinación General** | `[Coordinador del Proyecto]` | `README.md` / `avance.sh` | Creación del repositorio, supervisión en Codespaces, validación de Pull Requests y despliegue final en VMware. |
| **Módulo 01: Preparación del entorno** | `[Integrante Asignado - Módulo 01]` | `01_preparacion_entorno.sh` | Inicialización de directorios, permisos `0700`, archivo `limpieza.conf` y generador de datos sintéticos. |
| **Módulo 02: Análisis y Dry-run** | `[Integrante Asignado - Módulo 02]` | `02_analisis_dryrun.sh` | Escaneo seguro, filtros por `mtime`, exclusión de extensiones protegidas y cálculo de espacio recuperable. |
| **Módulo 03: Cuarentena y restauración** | `[Integrante Asignado - Módulo 03]` | `03_cuarentena_restauracion.sh` | Aislamiento transaccional, gestión de `cuarentena.tsv`, manejo de colisiones y restauración íntegra. |
| **Módulo 04: Automatización y mantenimiento** | `[Integrante Asignado - Módulo 04]` | `04_automatizacion_cron.sh` | Programación en `cron`, evaluación de retención desde fecha de aislamiento y purga segura. |

> **Adaptabilidad del equipo:** Si el equipo cuenta con menos de 4 desarrolladores, los Módulos 01 y 04 pueden ser asumidos por un mismo integrante debido a su afinidad administrativa; si cuenta con 5 integrantes, el quinto integrante asumirá el rol dedicado de aseguramiento de calidad (QA), diseño de pruebas sintéticas y documentación de evidencias en la máquina virtual VMware.

---

## 8. Tecnologías y Requisitos del Entorno

- **Sistema Operativo objetivo:** Distribuciones GNU/Linux (Ubuntu 22.04 / 24.04 LTS, Debian 12 o equivalentes).
- **Intérprete principal:** GNU Bash (`>= 5.0`).
- **Utilidades estándar requeridas:**
  - **GNU Coreutils:** `stat`, `mv`, `rm`, `mkdir`, `chmod`, `chown`, `date`, `du`, `df`, `sha256sum`, `touch`, `ln`, `id`, `realpath`.
  - **GNU Findutils:** `find`, `xargs`.
  - **Procesamiento de texto y bloqueo:** `awk`, `sed`, `grep`, `column`, `flock` (`util-linux`).
  - **Planificación:** `cron` (`crontab`).
  - **Opcional (solo en entorno gráfico):** `notify-send` (`libnotify-bin`).
- **Justificación sobre `trash-cli`:** Este proyecto **no utiliza `trash-cli`** porque el propósito académico e ingenieril consiste en diseñar e implementar desde cero una arquitectura propia de cuarentena con manifiesto auditable, políticas diferenciadas de retención, simulación preventiva para activos de diseño gráfico y control explícito de colisiones e integridad SHA-256.

---

## 9. Guía de Trabajo en GitHub Codespaces y Terminal Local

Es fundamental distinguir los dos entornos del proyecto:
- **GitHub Codespaces:** Entorno en la nube donde cada integrante investiga, escribe su código, ejecuta pruebas con archivos sintéticos y verifica su avance con `./avance.sh`.
- **Máquina Virtual VMware Workstation:** Entorno local GNU/Linux donde se realizará la integración final de los cuatro módulos terminados y la demostración frente al docente.

### 9.1. Cómo iniciar en GitHub Codespaces (Paso a Paso)
1. Ingresa a la página principal del repositorio en GitHub.
2. Haz clic en el botón verde **`<> Code`**, selecciona la pestaña **`Codespaces`** y pulsa **`Create codespace on main`** (o abre tu Codespace existente).
3. **Importante:** Al abrir Codespaces desde el repositorio, **los 6 archivos ya están clonados y disponibles en tu carpeta de trabajo**. **NO ejecutes `git clone` dentro de Codespaces.**
4. En la terminal inferior de Codespaces, comprueba los archivos disponibles:
   ```bash
   ls -la
   ```
5. Asigna permisos de ejecución a los scripts cuando inicies tus pruebas:
   ```bash
   chmod +x avance.sh 01_preparacion_entorno.sh 02_analisis_dryrun.sh 03_cuarentena_restauracion.sh 04_automatizacion_cron.sh
   ```
6. Consulta el estado actual del proyecto ejecutando la herramienta de seguimiento:
   ```bash
   ./avance.sh
   ```

### 9.2. Procedimiento Alternativo desde una Terminal Linux Local (o VMware)
Únicamente si trabajas fuera de Codespaces (por ejemplo, en una instalación local de Linux o durante la integración en la máquina virtual VMware), clona el repositorio por primera vez:
```bash
git clone <URL_DEL_REPOSITORIO_GITHUB>
cd limpieza-inteligente-linux
chmod +x *.sh
./avance.sh
```
Si la carpeta ya fue clonada anteriormente, **no vuelvas a ejecutar `git clone`**; simplemente entra al directorio (`cd limpieza-inteligente-linux`) y actualiza los cambios con `git pull`.

---

## 10. Flujo de Trabajo con Git, Guardado de Cambios y Pull Requests

Para proteger la estabilidad del proyecto, **ningún integrante debe trabajar ni hacer `git push` directamente sobre la rama `main`**. Cada módulo debe desarrollarse en su propia rama (*feature branch*).

### 10.1. Comandos de Git Explicados Paso a Paso

```bash
# 1. Verificar en qué rama estás y qué archivos tienen cambios locales
git status

# 2. Crear y cambiar a la rama específica de tu módulo (ejemplo para el Módulo 02)
git switch -c feature/modulo-02-dryrun

# 3. Revisar qué líneas exactas modificaste antes de preparar el guardado
git diff 02_analisis_dryrun.sh

# 4. Agregar ÚNICAMENTE tu archivo modificado al área de preparación (staging)
#    (Evita usar 'git add .' de forma indiscriminada para no subir archivos temporales de prueba)
git add 02_analisis_dryrun.sh

# 5. Registrar el commit en el historial local de tu contenedor con un mensaje claro
git commit -m "Implementa filtro de antiguedad y exclusiones en modulo 02 Dry-run"

# 6. Sincronizar y subir tus commits locales hacia el repositorio remoto en GitHub
git push -u origin feature/modulo-02-dryrun
```

### 10.2. Advertencias Críticas sobre el Guardado en Codespaces
- **Guardar en el editor (`Ctrl + S`) NO guarda los cambios en Git:** Solo modifica el archivo temporal dentro de tu sesión de Codespaces.
- **Ejecutar `git commit` NO sube los cambios a GitHub:** El commit permanece únicamente en tu contenedor local hasta que ejecutes `git push`.
- **Cómo comprobar que tu trabajo está seguro en GitHub:** Ejecuta `./avance.sh --git` o `git status`. El verificador te advertirá si tienes archivos sin confirmar (*uncommitted changes*) o commits pendientes de subir (*unpushed commits*).

### 10.3. Cómo Integrar tu Módulo mediante un Pull Request (PR)
1. Una vez que hayas ejecutado `git push -u origin <tu-rama>` y verificado tu módulo con `./avance.sh --verificar`, abre el repositorio en GitHub desde tu navegador.
2. Haz clic en el aviso **`Compare & pull request`** que aparecerá para tu rama.
3. En la descripción del Pull Request, pega la salida de `./avance.sh --detalle <numero_modulo>` mostrando las pruebas superadas.
4. Solicita la revisión del coordinador del proyecto. Solo tras la revisión y aprobación (`Validado`), el Pull Request se fusionará en `main`.

---

## 11. Cómo Desarrollar tu Módulo y Ejecutar el Seguimiento (`avance.sh`)

### 11.1. Estructura Interna de cada Archivo `.sh`
Abre el archivo `.sh` que te fue asignado. Encontrarás secciones claramente documentadas con comentarios:
- `# OBJETIVO`, `# PROBLEMA QUE RESUELVE`, `# RESPONSABILIDADES`
- `# ENTRADAS PREVISTAS` y `# SALIDAS ESPERADAS`
- `# FUNCIONALIDADES A DESARROLLAR` y `# REQUISITOS TÉCNICOS SUGERIDOS`
- `# CONSIDERACIONES DE SEGURIDAD` y `# ERRORES A CONTEMPLAR`
- `# CRITERIOS DE ACEPTACIÓN`, `# PRUEBAS A REALIZAR`, `# CONCEPTOS A INVESTIGAR` y `# TAREAS PENDIENTES`

Cada integrante tiene **libertad de implementación**: puedes organizar tus funciones, bucles y comandos (`find`, `stat`, `awk`, `while read`) de la forma que consideres más limpia y eficiente, siempre que respetes las entradas, salidas, reglas de seguridad y el contrato de verificación `--verificar`.

### 11.2. Uso del Sistema de Seguimiento (`avance.sh`)
El script `avance.sh` evalúa el progreso real basándose en **20 criterios funcionales ponderados** (5 criterios por módulo, 100 puntos por módulo) y nunca por cantidad de líneas de código ni número de commits.

Comandos disponibles de `avance.sh`:
```bash
# Mostrar la tabla general de progreso por integrante, módulo y avance global + estado de Git
./avance.sh

# Mostrar el desglose detallado de los 20 criterios funcionales y sus pesos
./avance.sh --detalle

# Ejecutar las pruebas funcionales automatizadas (--verificar) en un sandbox temporal seguro
./avance.sh --verificar

# Auditar exclusivamente el estado de sincronización de Git y ramas
./avance.sh --git
```

### 11.3. Escala de Estados y Ponderación de Progreso
Cada criterio funcional dentro de un módulo atraviesa los siguientes estados:
- **`PENDIENTE` (0 % del peso del criterio):** La funcionalidad aún no ha sido programada ni declarada.
- **`IMPLEMENTADO` (50 % del peso del criterio):** El integrante programó la funcionalidad y su bloque pasa las comprobaciones básicas o de autoverificación (`--verificar`), quedando pendiente de validación final.
- **`VALIDADO` (100 % del peso del criterio):** La funcionalidad supera tanto la prueba funcional automatizada como la revisión manual de seguridad e integración del coordinador.

A nivel de módulo, el estado global se clasifica en: `Pendiente` (0 %), `En desarrollo` (1 % – 49 %), `Implementado` (50 % – 99 %, cuando hay código implementado pero faltan validaciones) y `Completado` (100 %, alcanzado **únicamente cuando todos los criterios del módulo están en estado `VALIDADO`**).

---

## 12. Entorno de Pruebas con Archivos Sintéticos

**Regla de oro:** Durante el desarrollo en Codespaces y las pruebas iniciales, **nunca apuntes el sistema hacia carpetas personales reales**. Todas las pruebas deben ejecutarse sobre un árbol de directorios sintético controlado (por ejemplo, `/tmp/sandbox_limpieza_$USER`).

Puedes generar archivos sintéticos de distintas edades, tamaños y características con los siguientes comandos:

```bash
# Crear carpeta controlada de pruebas
SANDBOX="/tmp/sandbox_limpieza_$USER/origen"
mkdir -p "$SANDBOX/Downloads" "$SANDBOX/.cache" "$SANDBOX/renders/proyecto_activo/.git"

# 1. Archivo antiguo candidato a cuarentena (45 días de antigüedad, 2 MB)
dd if=/dev/zero of="$SANDBOX/Downloads/instalador_viejo.deb" bs=1M count=2 status=none
touch -d "45 days ago" "$SANDBOX/Downloads/instalador_viejo.deb"

# 2. Archivo reciente que NO debe tocarse (2 días de antigüedad)
echo "Boceto reciente" > "$SANDBOX/Downloads/notas_cliente.txt"
touch -d "2 days ago" "$SANDBOX/Downloads/notas_cliente.txt"

# 3. Archivos de diseño protegidos aunque sean antiguos (60 días) -> DEBEN EXCLUIRSE
touch -d "60 days ago" "$SANDBOX/Downloads/personaje_principal.blend"
touch -d "60 days ago" "$SANDBOX/Downloads/ilustracion_portada.KRA"
touch -d "60 days ago" "$SANDBOX/Downloads/logotipo_vectorial.svg"

# 4. Archivo antiguo con espacios y caracteres especiales en el nombre
echo "Render temporal" > "$SANDBOX/renders/render final (copia 01).tmp"
touch -d "20 days ago" "$SANDBOX/renders/render final (copia 01).tmp"

# 5. Archivos con el mismo nombre en diferentes subdirectorios (prueba de colisión)
mkdir -p "$SANDBOX/renders/escena_A" "$SANDBOX/renders/escena_B"
echo "Datos Escena A" > "$SANDBOX/renders/escena_A/cache_baked.bin"
echo "Datos Escena B" > "$SANDBOX/renders/escena_B/cache_baked.bin"
touch -d "35 days ago" "$SANDBOX/renders/escena_A/cache_baked.bin" "$SANDBOX/renders/escena_B/cache_baked.bin"
```

---

## 13. Política de Seguridad y Limitaciones Conocidas

### 13.1. Reglas de Seguridad Obligatorias
1. **Prohibición de ejecución como `root`:** Ningún módulo debe ejecutarse con `sudo` ni bajo `EUID == 0` para evitar comprometer archivos del sistema operativo.
2. **Inmutabilidad garantizada en *Dry-run*:** El Módulo 02 no puede contener llamadas a `rm`, `mv` ni `unlink` sobre los directorios analizados.
3. **Protección de extensiones de diseño gráfico:** Los archivos `.blend`, `.kra`, `.svg`, `.psd`, `.ai`, `.png` y `.xcf` (en mayúsculas o minúsculas) están excluidos por defecto.
4. **No seguimiento de enlaces simbólicos (`symlinks`):** `find` debe ejecutarse con `-P` (comportamiento por defecto) y excluir `-type l` para impedir ataques o fugas de alcance hacia directorios externos.
5. **Protección de repositorios y archivos en uso:** Se excluyen directorios `.git` y se verifica que los archivos candidatos no estén abiertos por procesos activos ni pertenezcan a otro usuario (`! -user "$USER"`).
6. **Restauración sin sobrescritura destructiva:** Si la ruta original ya está ocupada por un archivo nuevo, el Módulo 03 aborta la sobrescritura o restaura con sufijo seguro informando al usuario.
7. **Confinamiento estricto de la purga:** El Módulo 04 valida con `realpath` que todo archivo a eliminar resida físicamente dentro de `$CUARENTENA_BASE/aislados/` antes de invocar `rm -f --`.

### 13.2. Limitaciones Conocidas
- **La cuarentena NO es un sistema de respaldo (*backup*):** Aísla archivos dentro del mismo disco o sistema de archivos local para prevenir borrados accidentales, pero **no protege contra fallos físicos del disco duro, corrupción del sistema de archivos ni eliminaciones posteriores a la purga definitiva**.
- **Movimientos entre distintos sistemas de archivos (*cross-filesystem*):** Cuando `mv` traslada un archivo desde `/tmp` (a menudo montado en RAM como `tmpfs`) hacia `~/.papelera_segura/` (en `ext4`), el kernel realiza una copia seguida de eliminación en lugar de un renombrado atómico de inodo, lo que consume tiempo de E/S proporcional al tamaño del archivo.
- **Significado de `mtime`:** El filtro de antigüedad utiliza `mtime` (última modificación del contenido), ya que en la mayoría de sistemas Linux modernos `atime` está optimizado con `relatime` o deshabilitado (`noatime`).
