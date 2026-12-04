#!/usr/bin/env bash
# quick.sh — строка 1 дашборда Node Exporter Full: «Quick CPU / Mem / Disk».
#
# Повторяет 11 панелей строки 1 выражениями из дашборда (rYdddlPWk):
#   Pressure (CPU/Mem/I/O/Irq), CPU Busy, Sys Load, RAM Used, SWAP Used,
#   Root FS Used, CPU Cores, RAM Total, SWAP Total, RootFS Total, Uptime.
#
# Использование:
#   quick.sh --ds prometheus --selector '{job="node",instance="node-exporter:9100"}'
#   quick.sh --selector '…' --rate 5m --time 2026-12-04T00:00:00Z
#   quick.sh --selector '…' --json
#
# Флаги:
#   --ds NAME|UID   prometheus-датасорс (по умолчанию — дефолтный prometheus)
#   --selector SEL  обязателен, напр. '{job="node",instance="node-exporter:9100"}'
#                   (значения выдаёт discover.sh)
#   --rate DUR      окно rate(), аналог $__rate_interval (по умолчанию 1m)
#   --time T        момент оценки (по умолчанию now)
#   --json          машинный вывод
#   -h, --help      эта справка

set -euo pipefail

DS_ARG=""
SEL=""
RATE="1m"
TIME=""
JSON=0

die() { printf 'quick: %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ds)       DS_ARG="${2:-}"; shift 2 ;;
    --selector) SEL="${2:-}"; shift 2 ;;
    --rate)     RATE="${2:-}"; shift 2 ;;
    --time)     TIME="${2:-}"; shift 2 ;;
    --json)     JSON=1; shift ;;
    -h|--help)  sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)          die "неизвестный аргумент: $1" ;;
  esac
done

[[ -n "$SEL" ]] || die "укажите --selector, напр. '{job=\"node\",instance=\"node-exporter:9100\"}' (список: .opencode/agents/observability-node-exporter/scripts/discover.sh)"
[[ "$SEL" == \{*\} ]] || die "селектор должен быть в виде {…}, получено: $SEL"

command -v gcx >/dev/null || die "нужен gcx"
command -v jq  >/dev/null || die "нужен jq"

# --- датасорс --------------------------------------------------------------
DS_LIST="$(gcx datasources list -o json 2>/dev/null \
  | jq -s 'map(select(has("datasources")))|last|.datasources // []')"

if [[ -n "$DS_ARG" ]]; then
  DS_UID="$(jq -r --arg x "$DS_ARG" \
    '[.[] | select(.name == $x or .uid == $x)] | first | .uid // empty' <<<"$DS_LIST")"
  [[ -n "$DS_UID" ]] || die "датасорс '$DS_ARG' не найден"
else
  DS_UID="$(jq -r \
    '[.[] | select(.type == "prometheus")] | (map(select(.default)) + .)[0].uid // empty' \
    <<<"$DS_LIST")"
  [[ -n "$DS_UID" ]] || die "не найден prometheus-датасорс; укажите --ds"
fi

DS_NAME="$(jq -r --arg uid "$DS_UID" '.[] | select(.uid == $uid) | .name' <<<"$DS_LIST")"
DS_TYPE="$(jq -r --arg uid "$DS_UID" '.[] | select(.uid == $uid) | .type' <<<"$DS_LIST")"
[[ "$DS_TYPE" == "prometheus" ]] || die "датасорс '$DS_NAME' типа '$DS_TYPE', нужен prometheus"

# Добавляет метки к селектору: {a="b"} + 'mode="idle"' -> {a="b",mode="idle"}
sel_with() { printf '%s' "${1%\}},${2}}"; }

# --- запросы ---------------------------------------------------------------
TIME_ARGS=()
[[ -n "$TIME" ]] && TIME_ARGS=(--time "$TIME")

# Первая серия результата (вектор из одного значения).
qval() {
  gcx metrics query -d "$DS_UID" "$1" ${TIME_ARGS[@]+"${TIME_ARGS[@]}"} -o json 2>/dev/null \
    | jq -s -r 'map(select(has("data")))|last|.data.result[0].value[1] // empty'
}

# Максимум по нескольким сериям (напр. несколько ФС с mountpoint="/").
qmax() {
  gcx metrics query -d "$DS_UID" "$1" ${TIME_ARGS[@]+"${TIME_ARGS[@]}"} -o json 2>/dev/null \
    | jq -s -r 'map(select(has("data")))|last
        | [.data.result[]? | (.value[1]|tonumber? // empty)] | if length==0 then empty else max end'
}

# --- форматирование --------------------------------------------------------
human_bytes() {
  awk -v v="$1" 'BEGIN {
    n = split("B KiB MiB GiB TiB PiB", u, " "); i = 1;
    while (v >= 1024 && i < n) { v /= 1024; i++ }
    if (i == 1) printf "%.0f %s", v, u[i]; else printf "%.2f %s", v, u[i]
  }'
}

human_dur() {
  awk -v s="$1" 'BEGIN {
    s = int(s); d = int(s/86400); s -= d*86400
    h = int(s/3600); s -= h*3600; m = int(s/60); sec = s - m*60
    out = ""
    if (d) out = out d "d "
    if (h || d) out = out h "h "
    if (m || h || d) out = out m "m "
    out = out sec "s"
    printf "%s", out
  }'
}

pct()      { awk -v v="$1" 'BEGIN { printf "%.2f", v }'; }
pct_frac() { awk -v v="$1" 'BEGIN { printf "%.2f", v*100 }'; }
is_num()   { [[ "$1" =~ ^-?[0-9]+([.][0-9]+)?([eE][-+]?[0-9]+)?$ ]]; }

show_pct()      { if is_num "$1"; then printf '%s %%' "$(pct "$1")"; else printf '%s' "-"; fi; }
show_pct_frac() { if is_num "$1"; then printf '%s %%' "$(pct_frac "$1")"; else printf '%s' "-"; fi; }
show_bytes()    { if is_num "$1"; then human_bytes "$1"; else printf '%s' "-"; fi; }
show_num()      { if is_num "$1"; then printf '%s' "$1"; else printf '%s' "-"; fi; }

# --- значения панелей ------------------------------------------------------
SEL_IDLE="$(sel_with "$SEL" 'mode="idle"')"
SEL_ROOT="$(sel_with "$SEL" 'mountpoint="/",fstype!="rootfs"')"

TARGET_UP="$(qval "up${SEL}" || true)"

P_CPU="$(qval "rate(node_pressure_cpu_waiting_seconds_total${SEL}[${RATE}])" || true)"
P_MEM="$(qval "rate(node_pressure_memory_waiting_seconds_total${SEL}[${RATE}])" || true)"
P_IO="$(qval  "rate(node_pressure_io_waiting_seconds_total${SEL}[${RATE}])" || true)"
P_IRQ="$(qval "rate(node_pressure_irq_stalled_seconds_total${SEL}[${RATE}])" || true)"

CPU_BUSY="$(qval "100 * (1 - avg(rate(node_cpu_seconds_total${SEL_IDLE}[${RATE}])))" || true)"
SYS_LOAD="$(qval "scalar(node_load1${SEL}) * 100 / count(count(node_cpu_seconds_total${SEL}) by (cpu))" || true)"
RAM_USED="$(qval "clamp_min((1 - (node_memory_MemAvailable_bytes${SEL} / node_memory_MemTotal_bytes${SEL})) * 100, 0)" || true)"

SWAP_TOTAL="$(qval "node_memory_SwapTotal_bytes${SEL}" || true)"
SWAP_FREE="$(qval  "node_memory_SwapFree_bytes${SEL}" || true)"
SWAP_PCT=""
SWAP_OFF=0
if is_num "$SWAP_TOTAL" && is_num "$SWAP_FREE"; then
  if awk -v t="$SWAP_TOTAL" 'BEGIN { exit !(t == 0) }'; then
    SWAP_OFF=1; SWAP_PCT="0"
  else
    SWAP_PCT="$(awk -v t="$SWAP_TOTAL" -v f="$SWAP_FREE" 'BEGIN { printf "%.10f", (t-f)/t*100 }')"
  fi
fi

ROOT_USED="$(qmax "( (node_filesystem_size_bytes${SEL_ROOT} - node_filesystem_avail_bytes${SEL_ROOT}) / node_filesystem_size_bytes${SEL_ROOT} ) * 100" || true)"

CPU_CORES="$(qval "count(count(node_cpu_seconds_total${SEL}) by (cpu))" || true)"
RAM_TOTAL="$(qval "node_memory_MemTotal_bytes${SEL}" || true)"
ROOT_TOTAL="$(qval "node_filesystem_size_bytes${SEL_ROOT}" || true)"
UPTIME="$(qval "node_time_seconds${SEL} - node_boot_time_seconds${SEL}" || true)"

num_or_null() { if is_num "$1"; then printf '%s' "$1"; else printf 'null'; fi; }

# --- вывод -----------------------------------------------------------------
if [[ "$JSON" == "1" ]]; then
  jq -n \
    --arg ds "$DS_NAME" --arg uid "$DS_UID" --arg selector "$SEL" \
    --arg rate "$RATE" --arg time "${TIME:-now}" \
    --argjson pressure_cpu "$(num_or_null "$P_CPU")" \
    --argjson pressure_mem "$(num_or_null "$P_MEM")" \
    --argjson pressure_io  "$(num_or_null "$P_IO")" \
    --argjson pressure_irq "$(num_or_null "$P_IRQ")" \
    --argjson cpu_busy "$(num_or_null "$CPU_BUSY")" \
    --argjson sys_load "$(num_or_null "$SYS_LOAD")" \
    --argjson ram_used "$(num_or_null "$RAM_USED")" \
    --argjson swap_used "$(num_or_null "$SWAP_PCT")" \
    --argjson swap_off "$SWAP_OFF" \
    --argjson rootfs_used "$(num_or_null "$ROOT_USED")" \
    --argjson cpu_cores "$(num_or_null "$CPU_CORES")" \
    --argjson ram_total "$(num_or_null "$RAM_TOTAL")" \
    --argjson swap_total "$(num_or_null "$SWAP_TOTAL")" \
    --argjson rootfs_total "$(num_or_null "$ROOT_TOTAL")" \
    --argjson uptime "$(num_or_null "$UPTIME")" \
    --argjson target_up "$(num_or_null "$TARGET_UP")" \
    '{
      datasource: {name: $ds, uid: $uid},
      selector: $selector, rate: $rate, time: $time, target_up: $target_up,
      panels: {
        pressure: {cpu: $pressure_cpu, memory: $pressure_mem, io: $pressure_io, irq: $pressure_irq},
        cpu_busy: $cpu_busy, sys_load: $sys_load, ram_used: $ram_used,
        swap_used: $swap_used, swap_disabled: ($swap_off == 1),
        rootfs_used: $rootfs_used,
        cpu_cores: $cpu_cores, ram_total: $ram_total, swap_total: $swap_total,
        rootfs_total: $rootfs_total, uptime: $uptime
      }
    }'
  exit 0
fi

echo "datasource: $DS_NAME ($DS_UID)"
echo "selector:   $SEL"
echo "rate:       $RATE  (аналог \$__rate_interval)"
echo "time:       ${TIME:-now}  (UTC)"
echo
if is_num "$TARGET_UP" && [[ "$TARGET_UP" == "0" ]]; then
  echo "ВНИМАНИЕ: цель не скрейпится (up=0) — значения ниже будут пустыми."
  echo
fi

printf '| %-22s | %-18s | %s\n' "Панель" "Значение" "Единица"
printf '|%s|%s|%s\n' "------------------------" "--------------------" "------------"

row() { printf '| %-22s | %-18s | %s\n' "$1" "$2" "$3"; }

row "Pressure — CPU" "$(show_pct_frac "$P_CPU")" "percentunit"
row "Pressure — Mem" "$(show_pct_frac "$P_MEM")" "percentunit"
row "Pressure — I/O" "$(show_pct_frac "$P_IO")" "percentunit"
row "Pressure — Irq" "$(show_pct_frac "$P_IRQ")" "percentunit"
row "CPU Busy"        "$(show_pct "$CPU_BUSY")" "percent"
row "Sys Load"        "$(show_pct "$SYS_LOAD")" "percent"
row "RAM Used"        "$(show_pct "$RAM_USED")" "percent"
if [[ "$SWAP_OFF" == "1" ]]; then
  row "SWAP Used" "отключён (0 байт)" "percent"
else
  row "SWAP Used" "$(show_pct "$SWAP_PCT")" "percent"
fi
row "Root FS Used"    "$(show_pct "$ROOT_USED")" "percent"
row "CPU Cores"       "$(show_num "$CPU_CORES")" "short"
row "RAM Total"       "$(show_bytes "$RAM_TOTAL")" "bytes"
row "SWAP Total"      "$(show_bytes "$SWAP_TOTAL")" "bytes"
row "RootFS Total"    "$(show_bytes "$ROOT_TOTAL")" "bytes"
row "Uptime"          "$(if is_num "$UPTIME"; then human_dur "$UPTIME"; else echo "-"; fi)" "s"
