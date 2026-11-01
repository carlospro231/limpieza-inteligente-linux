#!/usr/bin/env bash
# ==============================================================================
# PROYECTO: Sistema Inteligente de Limpieza, Cuarentena y Recuperación en Linux
# ARCHIVO:  avance.sh
# FUNCIÓN:  Sistema Funcional de Seguimiento Individual, por Módulo y Global
# ==============================================================================
# Descripción:
#   Herramienta de coordinación para consultar el porcentaje de avance de cada
#   integrante y del proyecto global a partir de requisitos funcionales y
#   pruebas de verificación (--verificar), sin exigir código idéntico ni medir
#   líneas de código o número de commits.
#
#   Persistencia:
#   Lee los metadatos versionados directamente de los 4 scripts del repositorio
#   (# @CRITERIO: ID|PESO|ESTADO|DESCRIPCION), los combina con la ejecución en
#   vivo del protocolo '--verificar' en un entorno temporal seguro y audita el
#   estado de sincronización de Git para alertar sobre cambios no guardados o
#   commits locales no subidos a GitHub.
#
# Uso:
#   chmod +x avance.sh
#   ./avance.sh                  # Tabla resumen + métricas + auditoría Git
#   ./avance.sh --detalle [01]   # Desglose de los 20 criterios funcionales
#   ./avance.sh --verificar      # Ejecuta las pruebas '--verificar' de cada módulo
#   ./avance.sh --git            # Revisa únicamente el estado de sincronización Git
#   ./avance.sh --help           # Muestra ayuda completa
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

MODULOS=(
    "01_preparacion_entorno.sh"
    "02_analisis_dryrun.sh"
    "03_cuarentena_restauracion.sh"
    "04_automatizacion_cron.sh"
)

if [[ -t 1 ]]; then
    C_RESET="\033[0m"
    C_BOLD="\033[1m"
    C_GREEN="\033[32m"
    C_YELLOW="\033[33m"
    C_CYAN="\033[36m"
    C_RED="\033[31m"
else
    C_RESET=""
    C_BOLD=""
    C_GREEN=""
    C_YELLOW=""
    C_CYAN=""
    C_RED=""
fi

mostrar_ayuda() {
    cat << 'EOF'
Uso: ./avance.sh [OPCIÓN]

Opciones disponibles:
  (sin argumentos)       Muestra la tabla principal de avance por integrante y módulo,
                         resumen de criterios y estado de sincronización con Git.
  --detalle [MODULO]     Muestra el desglose de los criterios funcionales y sus pesos
                         (opcionalmente filtrado por 01, 02, 03 o 04).
  --verificar            Ejecuta el contrato '--verificar' de los cuatro módulos en un
                         entorno temporal sintético y contrasta pruebas reales vs estado.
  --git                  Audita si existen modificaciones locales sin commit o commits
                         locales pendientes de subir a GitHub (git push).
  --help, -h             Muestra esta ayuda.

Metodología de cálculo de porcentajes:
  - Cada módulo suma 100 puntos distribuidos en 5 criterios funcionales con peso propio.
  - Escala de valoración por criterio:
      * PENDIENTE    =   0 % del peso del criterio.
      * IMPLEMENTADO =  50 % del peso del criterio (código desarrollado y prueba superada,
                        pendiente de revisión manual del coordinador).
      * VALIDADO     = 100 % del peso del criterio (prueba funcional superada + revisión
                        manual aprobada).
  - Un módulo solo alcanza el 100 % y el estado 'Completado' cuando TODOS sus criterios
    se encuentran en estado VALIDADO y no presenta fallos en '--verificar'.
EOF
}

tiene_implementacion_activa() {
    local archivo="$1"
    [[ ! -f "$archivo" ]] && return 1
    local total_skip
    total_skip=$(grep -c 'echo "RESULTADO|M0.*|SKIP|' "$archivo" 2>/dev/null || true)
    if [[ "$total_skip" -lt 5 ]]; then
        return 0
    fi
    return 1
}

consultar_resultado_verificador() {
    local archivo="$1"
    local crit_id="$2"
    local salida="$3"
    local linea
    linea=$(printf "%s\n" "$salida" | grep -E "^RESULTADO\|${crit_id}\|" | head -n 1 || true)
    if [[ -z "$linea" ]]; then
        echo "NO_DISP"
    else
        echo "$linea" | awk -F'|' '{print $3}'
    fi
}

auditar_estado_git() {
    echo -e "${C_BOLD}==============================================================================${C_RESET}"
    echo -e "${C_BOLD} AUDITORÍA DE PERSISTENCIA Y SINCRONIZACIÓN CON GITHUB${C_RESET}"
    echo -e "${C_BOLD}==============================================================================${C_RESET}"

    if ! command -v git >/dev/null 2>&1 || ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        echo -e " ${C_YELLOW}[AVISO]${C_RESET} Este directorio aún no está inicializado como repositorio Git (.git)."
        echo -e "         Recuerda que el progreso local solo persiste entre sesiones de Codespaces"
        echo -e "         cuando realizas 'git commit' y 'git push' hacia GitHub."
        return 0
    fi

    local rama_actual
    rama_actual=$(git branch --show-current 2>/dev/null || echo "desconocida")
    echo -e " Rama activa actual : ${C_CYAN}${rama_actual:-HEAD desacoplado}${C_RESET}"

    if [[ "$rama_actual" == "main" || "$rama_actual" == "master" ]]; then
        echo -e " ${C_YELLOW}[RECOMENDACIÓN]${C_RESET} Estás sobre la rama principal (${rama_actual}). Para desarrollar"
        echo -e "                 tu módulo, crea tu rama con: git switch -c feature/modulo-XX"
    fi

    local cambios_locales
    cambios_locales=$(git status --porcelain 2>/dev/null || true)
    if [[ -n "$cambios_locales" ]]; then
        echo -e " ${C_RED}[ALERTA: CAMBIOS SIN GUARDAR EN GIT]${C_RESET}"
        echo -e " Tienes archivos modificados en el editor que AÚN NO tienen 'git commit':"
        while IFS= read -r lin; do
            [[ -n "$lin" ]] && echo "   $lin"
        done <<< "$cambios_locales"
        echo -e " -> Ejecuta: ${C_BOLD}git add <tu_archivo.sh> && git commit -m "Descripción del avance"${C_RESET}"
    else
        echo -e " ${C_GREEN}[OK]${C_RESET} Árbol de trabajo limpio (no hay modificaciones locales sin commit)."
    fi

    local upstream
    upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)
    if [[ -n "$upstream" ]]; then
        local adelanto
        adelanto=$(git rev-list --count "${upstream}..HEAD" 2>/dev/null || echo "0")
        if [[ "$adelanto" -gt 0 ]]; then
            echo -e " ${C_YELLOW}[ALERTA: COMMITS PENDIENTES DE SUBIR A GITHUB]${C_RESET}"
            echo -e " Tienes ${adelanto} commit(s) guardados localmente que NO se han sincronizado."
            echo -e " -> Ejecuta: ${C_BOLD}git push${C_RESET} para que el equipo y el coordinador vean tu avance."
        else
            echo -e " ${C_GREEN}[OK]${C_RESET} Rama sincronizada con el repositorio remoto (${upstream})."
        fi
    else
        echo -e " ${C_YELLOW}[AVISO]${C_RESET} La rama actual aún no tiene rama remota asociada (upstream)."
        echo -e "         Cuando hagas tu primer commit, súbelo con: ${C_BOLD}git push -u origin ${rama_actual:-tu-rama}${C_RESET}"
    fi
}

MODO="resumen"
FILTRO_MOD=""

case "${1:-}" in
    --help|-h)
        mostrar_ayuda
        exit 0
        ;;
    --git)
        auditar_estado_git
        exit 0
        ;;
    --detalle)
        MODO="detalle"
        FILTRO_MOD="${2:-}"
        ;;
    --verificar)
        MODO="verificar"
        FILTRO_MOD="${2:-}"
        ;;
    "")
        MODO="resumen"
        ;;
    *)
        echo "[ERROR] Opción no reconocida: $1. Usa './avance.sh --help' para ver opciones." >&2
        exit 1
        ;;
esac

SUMA_PUNTOS_GLOBAL=0
TOTAL_CRITERIOS=0
CRIT_PENDIENTES=0
CRIT_IMPLEMENTADOS=0
CRIT_VALIDADOS=0
CRIT_FALLIDOS_VERIF=0

declare -a FILAS_TABLA=()
declare -a DETALLES_CRITERIOS=()

for archivo in "${MODULOS[@]}"; do
    if [[ ! -f "$archivo" ]]; then
        FILAS_TABLA+=("Sin archivo|${archivo}|0 %|Archivo faltante")
        continue
    fi

    mod_id=$(grep -E '^# @MODULO_ID:' "$archivo" | head -n 1 | sed 's/^# @MODULO_ID:[[:space:]]*//')
    mod_nombre=$(grep -E '^# @MODULO_NOMBRE:' "$archivo" | head -n 1 | sed 's/^# @MODULO_NOMBRE:[[:space:]]*//')
    responsable=$(grep -E '^# @RESPONSABLE:' "$archivo" | head -n 1 | sed 's/^# @RESPONSABLE:[[:space:]]*//')

    [[ -z "$mod_id" ]] && mod_id="??"
    [[ -z "$mod_nombre" ]] && mod_nombre="$archivo"
    [[ -z "$responsable" ]] && responsable="Integrante asignado"

    salida_verif=$(bash "$archivo" --verificar 2>/dev/null || true)
    impl_activa=0
    if tiene_implementacion_activa "$archivo"; then
        impl_activa=1
    fi

    puntos_modulo=0
    peso_total_modulo=0
    c_pend=0
    c_impl=0
    c_val=0
    c_fail=0

    while IFS= read -r linea_crit; do
        [[ -z "$linea_crit" ]] && continue
        datos="${linea_crit#*@CRITERIO: }"
        IFS='|' read -r c_id c_peso c_estado c_desc <<< "$datos"

        TOTAL_CRITERIOS=$((TOTAL_CRITERIOS + 1))
        peso_total_modulo=$((peso_total_modulo + c_peso))

        res_verif=$(consultar_resultado_verificador "$archivo" "$c_id" "$salida_verif")
        estado_efectivo="$c_estado"

        if [[ "$c_estado" == "VALIDADO" || "$c_estado" == "IMPLEMENTADO" ]]; then
            if [[ "$res_verif" == "FAIL" ]]; then
                estado_efectivo="EN_DESARROLLO_CON_FALLO"
                c_fail=$((c_fail + 1))
                CRIT_FALLIDOS_VERIF=$((CRIT_FALLIDOS_VERIF + 1))
            elif [[ "$res_verif" == "SKIP" && "$impl_activa" -eq 0 ]]; then
                estado_efectivo="SIN_PRUEBA_REAL"
            fi
        elif [[ "$c_estado" == "PENDIENTE" && "$res_verif" == "PASS" ]]; then
            estado_efectivo="IMPLEMENTADO"
        fi

        aporte=0
        case "$estado_efectivo" in
            VALIDADO)
                aporte=$((c_peso))
                c_val=$((c_val + 1))
                CRIT_VALIDADOS=$((CRIT_VALIDADOS + 1))
                ;;
            IMPLEMENTADO)
                aporte=$(( (c_peso + 1) / 2 ))
                c_impl=$((c_impl + 1))
                CRIT_IMPLEMENTADOS=$((CRIT_IMPLEMENTADOS + 1))
                ;;
            EN_DESARROLLO_CON_FALLO)
                aporte=$(( c_peso / 4 ))
                c_impl=$((c_impl + 1))
                CRIT_IMPLEMENTADOS=$((CRIT_IMPLEMENTADOS + 1))
                ;;
            SIN_PRUEBA_REAL)
                aporte=0
                c_pend=$((c_pend + 1))
                CRIT_PENDIENTES=$((CRIT_PENDIENTES + 1))
                ;;
            *)
                aporte=0
                c_pend=$((c_pend + 1))
                CRIT_PENDIENTES=$((CRIT_PENDIENTES + 1))
                ;;
        esac

        puntos_modulo=$((puntos_modulo + aporte))
        DETALLES_CRITERIOS+=("${mod_id}|${c_id}|${c_peso}|${c_estado}|${res_verif}|${aporte}|${c_desc}")
    done < <(grep -E '^# @CRITERIO:' "$archivo")

    estado_modulo="Pendiente"
    if [[ "$puntos_modulo" -eq 0 && "$impl_activa" -eq 0 ]]; then
        estado_modulo="Pendiente"
    elif [[ "$c_val" -eq 5 && "$puntos_modulo" -eq 100 && "$c_fail" -eq 0 ]]; then
        estado_modulo="Completado"
    elif [[ "$c_val" -gt 0 && "$c_pend" -eq 0 && "$c_impl" -eq 0 ]]; then
        estado_modulo="Validado"
    elif [[ "$c_impl" -gt 0 && "$c_pend" -eq 0 ]]; then
        estado_modulo="Implementado"
    else
        estado_modulo="En desarrollo"
    fi

    SUMA_PUNTOS_GLOBAL=$((SUMA_PUNTOS_GLOBAL + puntos_modulo))
    FILAS_TABLA+=("${responsable}|${mod_nombre}|${puntos_modulo} %|${estado_modulo}")
done

AVANCE_GLOBAL=$(( SUMA_PUNTOS_GLOBAL / 4 ))
ESTADO_GLOBAL="Pendiente"
if [[ "$AVANCE_GLOBAL" -eq 100 && "$CRIT_VALIDADOS" -eq "$TOTAL_CRITERIOS" ]]; then
    ESTADO_GLOBAL="Completado"
elif [[ "$AVANCE_GLOBAL" -gt 0 || "$CRIT_IMPLEMENTADOS" -gt 0 || "$CRIT_VALIDADOS" -gt 0 ]]; then
    ESTADO_GLOBAL="En desarrollo"
fi

echo -e "${C_BOLD}==============================================================================${C_RESET}"
echo -e "${C_BOLD} SISTEMA DE SEGUIMIENTO DE AVANCE — LIMPIEZA INTELIGENTE LINUX${C_RESET}"
echo -e "${C_BOLD}==============================================================================${C_RESET}"
printf "%-24s | %-27s | %-8s | %-15s\n" "Integrante" "Módulo" "Avance" "Estado"
echo "-------------------------+-----------------------------+----------+----------------"

for fila in "${FILAS_TABLA[@]}"; do
    IFS='|' read -r f_resp f_mod f_av f_est <<< "$fila"
    printf "%-24s | %-27s | %8s | %-15s\n" "$f_resp" "$f_mod" "$f_av" "$f_est"
done

echo "-------------------------+-----------------------------+----------+----------------"
printf "%-24s | %-27s | %8s | %-15s\n" "Proyecto global" "Integración (4 módulos)" "${AVANCE_GLOBAL} %" "$ESTADO_GLOBAL"
echo "=============================================================================="

echo ""
echo -e "${C_BOLD}RESUMEN DE CRITERIOS FUNCIONALES (${TOTAL_CRITERIOS} criterios en total):${C_RESET}"
echo " - Criterios validados (100 % del peso)                   : ${CRIT_VALIDADOS} / ${TOTAL_CRITERIOS}"
echo " - Funcionalidades implementadas pero no validadas (50 %) : ${CRIT_IMPLEMENTADOS} / ${TOTAL_CRITERIOS}"
echo " - Criterios pendientes (0 % del peso)                    : ${CRIT_PENDIENTES} / ${TOTAL_CRITERIOS}"
if [[ "$CRIT_FALLIDOS_VERIF" -gt 0 ]]; then
    echo -e " - ${C_RED}Pruebas con fallo en --verificar                        : ${CRIT_FALLIDOS_VERIF}${C_RESET}"
fi

if [[ "$MODO" == "detalle" || "$MODO" == "verificar" ]]; then
    echo ""
    echo -e "${C_BOLD}==============================================================================${C_RESET}"
    echo -e "${C_BOLD} DESGLOSE DETALLADO DE CRITERIOS Y VERIFICACIÓN (--verificar)${C_RESET}"
    echo -e "${C_BOLD}==============================================================================${C_RESET}"
    printf "%-8s | %-4s | %-12s | %-8s | %-6s | %s\n" "Criterio" "Peso" "Declarado" "Prueba" "Puntos" "Descripción funcional"
    echo "---------+------+--------------+----------+--------+-----------------------------------"
    for item in "${DETALLES_CRITERIOS[@]}"; do
        IFS='|' read -r d_mod d_id d_peso d_est d_verif d_pts d_desc <<< "$item"
        if [[ -n "$FILTRO_MOD" && "$d_mod" != "$FILTRO_MOD" && "0${FILTRO_MOD}" != "$d_mod" ]]; then
            continue
        fi
        printf "%-8s | %4s | %-12s | %-8s | %6s | %s\n" "$d_id" "$d_peso" "$d_est" "$d_verif" "${d_pts}/${d_peso}" "$d_desc"
    done
    echo "=============================================================================="
fi

echo ""
auditar_estado_git
exit 0
