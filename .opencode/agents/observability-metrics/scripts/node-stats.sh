#!/usr/bin/env bash
# [AI] Интервальная статистика по узлам (CPU/RAM/Disk) из Prometheus через gcx.
#
# Зачем: дать по узлам статистику за интервал — avg/min/max/last и разбивку по
#        шагам. Метрики cpu/ram/disk можно брать вместе или по отдельности.
# Зависимости: gcx (настроенный контекст Grafana), jq, awk.
#
# Использование:
#   node-stats.sh                          # всё (cpu+ram+swap+disk+net), все узлы, 1h
#   node-stats.sh --metric full            # нагрузка + все справочные, один вызов
#   node-stats.sh --metric cpu,uptime      # список ключей через запятую
#   node-stats.sh --metric cpu             # только CPU
#   node-stats.sh --metric net --node laptop
#   node-stats.sh --metric swap            # swap, % (выключен -> «отключён»)
#   node-stats.sh --metric uptime          # справочный показатель
#   node-stats.sh --metric ram-total       # справочные в байтах
#   node-stats.sh --ds prometheus-1        # другой датасорс (имя или UID)
#   node-stats.sh --metric cpu --cpu-mode user
#   node-stats.sh --mode summary           # только итоги, без разбивки
#   node-stats.sh --mode timeline --step 5m
#   node-stats.sh --list                   # справочник ключей
#
# Опции:
#   -m, --metric M    all|full|<ключ>|<ключ,ключ,...>.
#                     all  = cpu+ram+swap+disk+net;
#                     full = all + cpus,uptime,ram-total,swap-total,disk-size;
#                     ключи: cpu|ram|swap|disk|net|cpus|uptime|ram-total|swap-total|disk-size.
#                     (по умолчанию all).
#       --cpu-mode M  all|total|user|system|iowait|irq|softirq|nice|steal|idle.
#                     all (по умолчанию) — TOTAL + разбивка по режимам.
#       --iface M     physical (по умолчанию) | all | <device> — сетевые интерфейсы.
#       --rate DUR    окно rate() для CPU/сети (1m, 5m). По умолчанию 1m —
#                     ловит короткие пики, как Grafana ($__rate_interval).
#                     Для сглаженных трендов 5m.
#   -n, --node NAME   Узел: имя или адрес (можно повторять). По умолчанию все.
#       --mode MODE   all|summary|timeline (по умолчанию all).
#       --since DUR   Окно «назад» (1h, 24h, 7d). По умолчанию 1h.
#       --from TIME   Начало интервала (RFC3339). Альтернатива --since.
#       --to TIME     Конец интервала.
#       --step DUR    Шаг разбивки (1m, 5m, 15m). По умолчанию 5m.
#       --ds NAME|UID Датасорс Prometheus (имя или UID). По умолчанию первый.
#       --uid UID     Явный UID Prometheus-датасорса (низкоуровневый).
#       --list        Справочник ключей: датасорсы/узлы/точки/показатели.
#
# Коды выхода:
#   0 — успех
#   2 — неверные аргументы
#   3 — нет gcx, jq или awk
#   4 — не найден Prometheus-датасорс
#   5 — ошибка запроса к Prometheus
set -euo pipefail

PROG="$(basename "$0")"

DS_UID="${PROMETHEUS_DATASOURCE_UID:-}"
DS=""            # имя или UID датасорса (--ds)
METRIC="all"
CPU_MODE="all"   # all | total | user | system | iowait | irq | softirq | nice | steal | idle
IFACE="physical" # physical | all | <device> — какие сетевые интерфейсы
RATE="1m"        # окно rate()/ирate для скоростных метрик (CPU, сеть)
NODES=()
MODE="all"
SINCE=""
FROM=""
TO=""
STEP="5m"
LIST=0

# Селектор реальных ФС (без tmpfs/overlay), чтобы диск не считал /run, /tmp и пр.
FS_FILTER='fstype=~"ext4|xfs|btrfs|vfat"'

die() {
  local code="$1"; shift
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit "$code"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -m|--metric) METRIC="${2:-}"; shift 2 ;;
    --cpu-mode)  CPU_MODE="${2:-}"; shift 2 ;;
    --iface)     IFACE="${2:-}"; shift 2 ;;
    --rate)      RATE="${2:-}"; shift 2 ;;
    -n|--node)   NODES+=("${2:-}"); shift 2 ;;
    --mode)      MODE="${2:-}"; shift 2 ;;
    --since)     SINCE="${2:-}"; shift 2 ;;
    --from)      FROM="${2:-}"; shift 2 ;;
    --to)        TO="${2:-}"; shift 2 ;;
    --step)      STEP="${2:-}"; shift 2 ;;
    --ds)        DS="${2:-}"; shift 2 ;;
    --uid)       DS_UID="${2:-}"; shift 2 ;;
    --list)      LIST=1; shift ;;
    -h|--help)   sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"
command -v awk >/dev/null 2>&1 || die 3 "не найден awk"

case "$MODE" in
  all|summary|timeline) ;;
  *) die 2 "неизвестный режим: $MODE (all|summary|timeline)" ;;
esac

# --metric принимает ключ или список через запятую, плюс:
#   all  = cpu,ram,swap,disk,net
#   full = all + cpus,uptime,ram-total,swap-total,disk-size
declare -A WANT=()
add_want() {
  case "$1" in
    all)  for k in cpu ram swap disk net; do WANT[$k]=1; done ;;
    full) for k in cpu ram swap disk net cpus uptime ram-total swap-total disk-size; do WANT[$k]=1; done ;;
    "")   ;;
    cpu|ram|swap|disk|net|cpus|uptime|ram-total|swap-total|disk-size) WANT[$1]=1 ;;
    *) die 2 "неизвестная метрика: $1 (all|full|cpu|ram|swap|disk|net|cpus|uptime|ram-total|swap-total|disk-size)" ;;
  esac
}
IFS=',' read -ra _metric_parts <<<"$METRIC"
for _p in "${_metric_parts[@]}"; do add_want "${_p// /}"; done

# want KEY — запрошен ли ключ.
want() { [[ -n "${WANT[$1]:-}" ]]; }
case "$MODE" in
  all|summary|timeline) ;;
  *) die 2 "неизвестный режим: $MODE (all|summary|timeline)" ;;
esac
case "$CPU_MODE" in
  all|total|user|system|iowait|irq|softirq|nice|steal|idle) ;;
  *) die 2 "неизвестный --cpu-mode: $CPU_MODE (all|total|user|system|iowait|irq|softirq|nice|steal|idle)" ;;
esac
if [[ -n "$FROM" && -n "$SINCE" ]]; then
  die 2 "--from и --since взаимоисключающи"
fi
[[ -z "$FROM" && -z "$SINCE" ]] && SINCE="1h"

# Резолвим Prometheus-датасорс.
# Приоритет: --uid (UID) → --ds (имя или UID) → первый prometheus.
if [[ -n "$DS" ]]; then
  # --ds может быть именем или UID — ищем по обоим полям.
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r --arg q "$DS" '[.datasources[] | select(.type == "prometheus")
        | select(.uid == $q or .name == $q)][0].uid // empty')"
  [[ -n "$DS_UID" ]] || die 4 "датасорс не найден: $DS (см. --list)"
elif [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[] | select(.type == "prometheus")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Prometheus-датасорс не найден (задай --ds, --uid или PROMETHEUS_DATASOURCE_UID)"

time_args=()
if [[ -n "$SINCE" ]]; then
  time_args+=(--since "$SINCE")
else
  time_args+=(--from "$FROM")
  [[ -n "$TO" ]] && time_args+=(--to "$TO")
fi

# --- какой узел фильтруем: --node принимает instance ИЛИ nodename ---
# (например, --node laptop или --node host.docker.internal:9100).
# nodename есть только у node_uname_info, поэтому имена резолвим в instance.
RESOLVED=()
if [[ ${#NODES[@]} -gt 0 ]]; then
  for n in "${NODES[@]}"; do
    # Сопоставление по подстроке (PromQL =~ якорится целиком, поэтому .*).
    hit="$(gcx metrics query -d "$DS_UID" "node_uname_info{instance=~\".*$n.*\"}" "${time_args[@]}" -o json 2>/dev/null \
      | jq -r '.data.result[]?.metric.instance')"
    if [[ -z "$hit" ]]; then
      hit="$(gcx metrics query -d "$DS_UID" "node_uname_info{nodename=~\".*$n.*\"}" "${time_args[@]}" -o json 2>/dev/null \
        | jq -r '.data.result[]?.metric.instance')"
    fi
    [[ -n "$hit" ]] || die 2 "узел не найден: $n (см. --list)"
    while IFS= read -r h; do [[ -n "$h" ]] && RESOLVED+=("$h"); done <<<"$hit"
  done
  NODES=("${RESOLVED[@]}")
fi

inst_filter=""
if [[ ${#NODES[@]} -gt 0 ]]; then
  esc=""
  for n in "${NODES[@]}"; do esc+="$n|"; done
  esc="${esc%|}"
  inst_filter="instance=~\"$esc\""
fi
# Собирает селектор из непустых частей через запятую (без ведущей запятой).
# Пустой набор даёт пустую строку (селектора нет) — метрика вызывается без {}.
selector() {
  local out="" p
  for p in "$@"; do
    [[ -n "$p" ]] || continue
    out+="${out:+,}$p"
  done
  [[ -n "$out" ]] && printf '{%s}' "$out"
  return 0
}

# TOTAL = сумма non-idle режимов (а не 100*(1-idle)): при старте таргета ряд
# idle может дать выброс и TOTAL разойдётся с разбивкой. Сумма режимов всегда
# согласована с тем, что печатается ниже, и совпадает с Grafana «Busy».
EXPR_CPU_TOTAL="100 * avg by(instance)(sum without(mode)(rate(node_cpu_seconds_total$(selector "mode!=\"idle\"" "$inst_filter")[$RATE])))"
EXPR_CPU_BY_MODE="100 * avg by(instance,mode)(rate(node_cpu_seconds_total$(selector "mode!=\"idle\"" "$inst_filter")[$RATE]))"
# Выражение для одного режима CPU (user/system/iowait/...).
cpu_mode_expr() {
  local m="$1"
  printf '100 * avg by(instance)(rate(node_cpu_seconds_total%s[%s]))' "$(selector "mode=\"$m\"" "$inst_filter")" "$RATE"
}
EXPR_RAM="100 * (1 - node_memory_MemAvailable_bytes$(selector "$inst_filter") / node_memory_MemTotal_bytes$(selector "$inst_filter"))"
EXPR_DISK="100 * (1 - node_filesystem_avail_bytes$(selector "$FS_FILTER" "$inst_filter") / node_filesystem_size_bytes$(selector "$FS_FILTER" "$inst_filter"))"
# Swap: процент использования, но только если swap вообще есть.
# clamp_min(SwapTotal,1) убирает деление на 0, множитель (SwapTotal>0) обнуляет
# результат при выключенном swap (SwapTotal=0) — иначе было бы NaN.
EXPR_SWAP="((node_memory_SwapTotal_bytes$(selector "$inst_filter") - node_memory_SwapFree_bytes$(selector "$inst_filter")) / clamp_min(node_memory_SwapTotal_bytes$(selector "$inst_filter"), 1)) * 100"

# --- «под потребность»: отдельные справочные показатели (не входят в all) ---
EXPR_CPUS="count by(instance)(count by(instance,cpu)(node_cpu_seconds_total$(selector "mode=\"idle\"" "$inst_filter")))"
EXPR_UPTIME="node_time_seconds$(selector "$inst_filter") - node_boot_time_seconds$(selector "$inst_filter")"
EXPR_RAM_TOTAL="node_memory_MemTotal_bytes$(selector "$inst_filter")"
EXPR_SWAP_TOTAL="node_memory_SwapTotal_bytes$(selector "$inst_filter")"
EXPR_DISK_SIZE="node_filesystem_size_bytes$(selector "mountpoint=\"/\"" "fstype!=\"rootfs\"" "$inst_filter")"

# --- сеть: скорость в бит/с (bytes/с * 8) ---
# Фильтр по интерфейсам: physical (без виртуальных) | all | конкретное имя.
# По умолчанию physical: исключаем lo, veth*, docker*, br-*, virbr*, tun*, tap*.
IFACE_EXCLUDE='device!~"^(lo|veth.*|docker.*|br-.*|virbr.*|tun.*|tap.*|vnet.*)$"'
if [[ "$IFACE" == "all" ]]; then
  iface_filter="$(selector "$inst_filter")"
elif [[ "$IFACE" == "physical" ]]; then
  iface_filter="$(selector "$inst_filter" "$IFACE_EXCLUDE")"
else
  iface_filter="$(selector "$inst_filter" "device=\"$IFACE\"")"
fi
EXPR_NET_RX="rate(node_network_receive_bytes_total$iface_filter[$RATE]) * 8"
EXPR_NET_TX="rate(node_network_transmit_bytes_total$iface_filter[$RATE]) * 8"

# --- --list: справочник ключей для маппинга ---
# Шаг 1 всегда: какие ключи вообще доступны, чтобы потом вызвать скрипт с
# правильным параметром. Отдаём три раздела: узлы, точки монтирования,
# показатели.
if [[ "$LIST" == 1 ]]; then
  echo "== ДАТАСОРСЫ (--ds принимает имя или UID; по умолчанию первый) =="
  gcx datasources list -o json 2>/dev/null \
    | jq -r '.datasources[] | select(.type == "prometheus")
        | "\(.name)\t\(.uid)\t\(.url)"' \
    | awk -F'\t' '{printf "  %-16s uid=%-18s %s\n", $1, $2, $3}'
  echo
  echo "== УЗЛЫ (--node принимает имя или адрес) =="
  gcx metrics query -d "$DS_UID" 'node_uname_info' "${time_args[@]}" -o json 2>/dev/null \
    | jq -r '.data.result[]?
        | "\(.metric.nodename // "?")\t\(.metric.instance)\t\(.metric.job // "?")"' \
    | LC_ALL=C sort -u \
    | awk -F'\t' '{printf "  %-20s instance=%-28s job=%s\n", $1, $2, $3}'
  echo
  echo "== ТОЧКИ МОНТИРОВАНИЯ (диск) =="
  gcx metrics query -d "$DS_UID" "count by(instance,mountpoint)(node_filesystem_size_bytes{$FS_FILTER})" "${time_args[@]}" -o json 2>/dev/null \
    | jq -r '.data.result[]? | "\(.metric.instance)\t\(.metric.mountpoint)"' \
    | LC_ALL=C sort -u \
    | awk -F'\t' '{printf "  %-28s %s\n", $1, $2}'
  echo
  echo "== ПОКАЗАТЕЛИ (--metric) =="
  printf '  %-11s %s\n' full "всё: нагрузка + справочные (один вызов)"
  printf '  %-11s %s\n' all "cpu+ram+swap+disk+net (по умолчанию)"
  printf '  %-11s %s\n' cpu "загрузка CPU, % (разбивка по режимам)"
  printf '  %-11s %s\n' ram "использование RAM, %"
  printf '  %-11s %s\n' swap "использование swap, % (при выключенном — «отключён»)"
  printf '  %-11s %s\n' disk "заполнение диска, % (по mountpoint)"
  printf '  %-11s %s\n' net "сеть rx/tx, бит/с (по умолчанию — физические интерфейсы)"
  echo "  --- справочные (не входят в all; сюда же можно списком через запятую) ---"
  printf '  %-11s %s\n' cpus "число ядер CPU"
  printf '  %-11s %s\n' uptime "время с загрузки"
  printf '  %-11s %s\n' ram-total "всего RAM, байты"
  printf '  %-11s %s\n' swap-total "всего swap, байты (0 = отключён)"
  printf '  %-11s %s\n' disk-size "размер ФС /, байты"
  echo "  примеры: --metric full   |   --metric cpu,uptime,swap-total"
  echo
  echo "== РЕЖИМЫ CPU (--cpu-mode) =="
  printf '  %-8s %s\n' all "TOTAL + разбивка по режимам (по умолчанию)"
  printf '  %-8s %s\n' total "только суммарная загрузка (сумма non-idle режимов)"
  printf '  %-8s %s\n' "user|system|iowait|irq|softirq|nice|steal|idle" "только один режим"
  echo
  echo "== ИНТЕРФЕЙСЫ СЕТИ (--iface) =="
  printf '  %-8s %s\n' physical "без виртуальных (lo/veth/docker/br/virbr/…), по умолчанию"
  printf '  %-8s %s\n' all "все интерфейсы"
  printf '  %-8s %s\n' "<dev>" "конкретный (wlp0s20f3, enp0s31f6, …)"
  echo
  echo "== ОКНО rate() (--rate) =="
  printf '  %-8s %s\n' "1m" "по умолчанию; ловит короткие пики (как Grafana)"
  printf '  %-8s %s\n' "5m" "сглаживает пики, для общих трендов"
  exit 0
fi

# Список узлов, если явно не заданы — берём из up/node.
if [[ ${#NODES[@]} -eq 0 ]]; then
  mapfile -t NODES < <(
    gcx metrics query -d "$DS_UID" 'count by(instance)(node_cpu_seconds_total)' "${time_args[@]}" -o json 2>/dev/null \
      | jq -r '.data.result[]?.metric.instance' | LC_ALL=C sort -u
  )
fi

# query_range → строки "instance<TAB>extra<TAB>timestamp<TAB>value".
# extra: для disk — mountpoint, для cpu по режимам — режим, иначе пусто.
fetch() {
  local expr="$1"
  gcx metrics query -d "$DS_UID" "$expr" "${time_args[@]}" --step "$STEP" -o json 2>/dev/null \
    | jq -r '.data.result[]? | (.metric.mountpoint // "") as $mp
        | .metric.instance as $ins
        | .values[]? | "\($ins)\t\($mp)\t\(.[0])\t\(.[1])"'
}

# Сеть: instance<TAB>device<TAB>ts<TAB>value. extra = "rx device"/"tx device".
fetch_net() {
  local expr="$1" dir="$2"
  gcx metrics query -d "$DS_UID" "$expr" "${time_args[@]}" --step "$STEP" -o json 2>/dev/null \
    | jq -r --arg d "$dir" '.data.result[]? | .metric.instance as $ins | (.metric.device // "?") as $dev
        | .values[]? | "\($ins)\t\($d) \($dev)\t\(.[0])\t\(.[1])"'
}

# CPU по режимам: instance<TAB>mode<TAB>ts<TAB>value.
fetch_cpu_modes() {
  gcx metrics query -d "$DS_UID" "$EXPR_CPU_BY_MODE" "${time_args[@]}" --step "$STEP" -o json 2>/dev/null \
    | jq -r '.data.result[]? | .metric.instance as $ins | .metric.mode as $m
        | .values[]? | "\($ins)\t\($m)\t\(.[0])\t\(.[1])"'
}

# CPU total: instance<TAB>(пусто)<TAB>ts<TAB>value.
fetch_cpu_total() {
  gcx metrics query -d "$DS_UID" "$EXPR_CPU_TOTAL" "${time_args[@]}" --step "$STEP" -o json 2>/dev/null \
    | jq -r '.data.result[]? | .metric.instance as $ins
        | .values[]? | "\($ins)\t\t\(.[0])\t\(.[1])"'
}

# Один режим CPU: instance<TAB>(пусто)<TAB>ts<TAB>value.
fetch_cpu_one() {
  local m="$1"
  gcx metrics query -d "$DS_UID" "$(cpu_mode_expr "$m")" "${time_args[@]}" --step "$STEP" -o json 2>/dev/null \
    | jq -r '.data.result[]? | .metric.instance as $ins
        | .values[]? | "\($ins)\t\t\(.[0])\t\(.[1])"'
}

# Печать статистики по одному набору строк.
# $1 — заголовок-метрика ("CPU %" и т.п.), $2 — label столбца key, $3 — описание окна
report() {
  local title="$1" rows="$2"
  [[ -n "$rows" ]] || return 0
  printf '%s\n' "## $title"
  # Группируем по (instance, mountpoint) через awk, считая avg/min/max/last.
  printf '%s\n' "$rows" | awk -F'\t' '
    { key=$1 (($2=="")?"":" ["$2"]"); v=$4+0
      ts=$3+0
      n[key]++; sum[key]+=v
      if (!(key in mn) || v<mn[key]) mn[key]=v
      if (!(key in mx) || v>mx[key]) mx[key]=v
      if (!(key in lastts) || ts>lastts[key]) { lastts[key]=ts; last[key]=v }
      if (!(key in firstts) || ts<firstts[key]) firstts[key]=ts
      order[key]=1
    }
    END {
      for (k in order)
        printf "%s\t%.2f\t%.2f\t%.2f\t%.2f\t%d\t%d\t%d\n",
          k, (n[k]?sum[k]/n[k]:0), mn[k], mx[k], last[k], n[k], firstts[k], lastts[k]
    }' | LC_ALL=C sort -t$'\t' -k1,1 | awk -F'\t' '
    { printf "  %s\n", $1
      printf "    avg %8.2f  min %8.2f  max %8.2f  last %8.2f  (точек %d, %s..%s)\n",
        $2, $3, $4, $5, $6, strftime("%m-%d %H:%M", $7), strftime("%m-%d %H:%M", $8) }'
  printf '\n'
}

report_timeline() {
  local title="$1" rows="$2"
  [[ -n "$rows" ]] || return 0
  printf '%s\n' "## $title — по шагам ($STEP)"
  printf '%s\n' "$rows" | awk -F'\t' '
    { key=$1 (($2=="")?"":" ["$2"]")
      printf "%s\t%s\t%.2f\n", strftime("%m-%d %H:%M", $3+0), key, $4+0 }
  ' | sort -k1,1 -k2,2 | awk -F'\t' '{printf "  %s  %-28s %8.2f\n", $1, $2, $3}'
  printf '\n'
}

do_metric() {
  local key="$1" expr="$2" title="$3"
  want "$key" || return 0
  local rows
  rows="$(fetch "$expr")" || die 5 "запрос метрики $key не удался"
  if [[ -z "$rows" ]]; then
    printf '## %s — нет данных за окно\n\n' "$title"
    return 0
  fi
  if [[ "$MODE" == "all" || "$MODE" == "summary" ]]; then
    report "$title" "$rows"
  fi
  if [[ "$MODE" == "all" || "$MODE" == "timeline" ]]; then
    report_timeline "$title" "$rows"
  fi
  return 0
}

# --- CPU: TOTAL и/или разбивка по режимам ---
# Ключ строки = "instance mode", чтобы iowait/user/system были отдельными
# строками и рост нужного режима был виден сразу.
do_cpu() {
  want cpu || return 0
  local rows=""

  if [[ "$CPU_MODE" == "total" || "$CPU_MODE" == "all" ]]; then
    rows+="$(fetch_cpu_total | awk -F'\t' '{print $1"\tTOTAL\t"$3"\t"$4}')"$'\n'
  fi
  if [[ "$CPU_MODE" == "all" ]]; then
    rows+="$(fetch_cpu_modes | awk -F'\t' '{print $1"\t"$2"\t"$3"\t"$4}')"$'\n'
  elif [[ "$CPU_MODE" != "total" ]]; then
    rows+="$(fetch_cpu_one "$CPU_MODE" | awk -F'\t' -v m="$CPU_MODE" '{print $1"\t"m"\t"$3"\t"$4}')"$'\n'
  fi
  rows="${rows%$'\n'}"

  if [[ -z "$rows" ]]; then
    printf '## CPU — нет данных за окно\n\n'
    return 0
  fi
  printf '## CPU %% (по режимам)\n'
  if [[ "$MODE" == "all" || "$MODE" == "summary" ]]; then
    # Сводка: для каждого instance строки TOTAL и режимы.
    printf '%s\n' "$rows" | awk -F'\t' '
      { key=$1" ["$2"]"; v=$4+0; ts=$3+0
        n[key]++; sum[key]+=v
        if (!(key in mn) || v<mn[key]) mn[key]=v
        if (!(key in mx) || v>mx[key]) mx[key]=v
        if (!(key in lt) || ts>lt[key]) { lt[key]=ts; last[key]=v }
      }
      END { for (k in n)
        printf "%s\t%.2f\t%.2f\t%.2f\t%.2f\t%d\n", k, sum[k]/n[k], mn[k], mx[k], last[k], n[k]
      }' | LC_ALL=C sort -t$'\t' -k1,1 | awk -F'\t' '
      { printf "    %-44s avg %7.2f  min %7.2f  max %7.2f  last %7.2f  (точек %d)\n", $1, $2, $3, $4, $5, $6 }'
  fi
  if [[ "$MODE" == "all" || "$MODE" == "timeline" ]]; then
    printf '  по шагам (%s):\n' "$STEP"
    printf '%s\n' "$rows" | awk -F'\t' '
      { printf "%s\t%s [%s]\t%.2f\n", strftime("%m-%d %H:%M", $3+0), $1, $2, $4+0 }' \
      | sort -k1,1 -k2,2 | awk -F'\t' '{printf "    %s  %-46s %7.2f\n", $1, $2, $3}'
  fi
  printf '\n'
  return 0
}

# --- Сеть: rx/tx в бит/с, с человекочитаемым форматированием ---
# Печатает "1.2 Mbit/s" и т.п. Внутри — скорость в бит/с.
human_bps() {
  awk -v b="$1" 'BEGIN{
    split("bit/s kbit/s Mbit/s Gbit/s Tbit/s", u, " ")
    i=1
    while (b>=1000 && i<5) { b/=1000; i++ }
    printf "%.2f %s", b, u[i]
  }'
}

do_net() {
  want net || return 0
  local rows
  rows="$(
    fetch_net "$EXPR_NET_RX" rx | awk -F'\t' '{print $1"\t"$2"\t"$3"\t"$4}'
    fetch_net "$EXPR_NET_TX" tx | awk -F'\t' '{print $1"\t"$2"\t"$3"\t"$4}'
  )"
  if [[ -z "$rows" ]]; then
    printf '## Сеть — нет данных за окно\n\n'
    return 0
  fi
  printf '## Сеть (бит/с)\n'
  if [[ "$MODE" == "all" || "$MODE" == "summary" ]]; then
    printf '%s\n' "$rows" | awk -F'\t' '
      { key=$1" ["$2"]"; v=$4+0; ts=$3+0
        n[key]++; sum[key]+=v
        if (!(key in mn) || v<mn[key]) mn[key]=v
        if (!(key in mx) || v>mx[key]) mx[key]=v
        if (!(key in lt) || ts>lt[key]) { lt[key]=ts; last[key]=v }
      }
      END { for (k in n)
        printf "%s\t%.2f\t%.2f\t%.2f\t%.2f\t%d\n", k, sum[k]/n[k], mn[k], mx[k], last[k], n[k]
      }' | LC_ALL=C sort -t$'\t' -k1,1 | while IFS=$'\t' read -r k a mn mx last cnt; do
        printf '    %-40s avg %12s  max %12s  last %12s  (точек %s)\n' \
          "$k" "$(human_bps "$a")" "$(human_bps "$mx")" "$(human_bps "$last")" "$cnt"
      done
  fi
  if [[ "$MODE" == "all" || "$MODE" == "timeline" ]]; then
    printf '  по шагам (%s):\n' "$STEP"
    printf '%s\n' "$rows" | awk -F'\t' '
      { printf "%s\t%s\t%.2f\n", strftime("%m-%d %H:%M", $3+0), $1" ["$2"]", $4+0 }' \
      | sort -k1,1 -k2,2 | while IFS=$'\t' read -r ts k v; do
        printf '    %s  %-42s %12s\n' "$ts" "$k" "$(human_bps "$v")"
      done
  fi
  printf '\n'
  return 0
}

# --- Swap: при выключенном swap (SwapTotal=0) пишем «отключён», а не 0% ---
do_swap() {
  want swap || return 0
  # Смотрим SwapTotal по каждому instance.
  local totals
  totals="$(gcx metrics query -d "$DS_UID" "$EXPR_SWAP_TOTAL" "${time_args[@]}" -o json 2>/dev/null \
    | jq -r '.data.result[]? | "\(.metric.instance)\t\(.value[1])"')"
  local rows
  rows="$(fetch "$EXPR_SWAP")" || die 5 "запрос swap не удался"

  printf '## Swap %%\n'
  # Если у instance SwapTotal=0 — swap отключён.
  if [[ -n "$totals" ]]; then
    printf '%s\n' "$totals" | awk -F'\t' '$2+0 == 0 { printf "    %-44s отключён (0 байт)\n", $1 }'
  fi
  # Показываем проценты только по тем, у кого swap есть.
  local enabled
  enabled="$(printf '%s\n' "$totals" | awk -F'\t' '$2+0 > 0 {print $1}')"
  if [[ -n "$rows" && -n "$enabled" ]]; then
    printf '%s\n' "$rows" | awk -F'\t' -v en="$enabled" '
      BEGIN { nsplit=split(en, arr, "\n"); for (i=1;i<=nsplit;i++) ok[arr[i]]=1 }
      ok[$1] { key=$1; v=$4+0; ts=$3+0
        n[key]++; sum[key]+=v
        if (!(key in mn) || v<mn[key]) mn[key]=v
        if (!(key in mx) || v>mx[key]) mx[key]=v
        if (!(key in lt) || ts>lt[key]) { lt[key]=ts; last[key]=v }
      }
      END { for (k in n) printf "    %-44s avg %7.2f  min %7.2f  max %7.2f  last %7.2f\n", k, sum[k]/n[k], mn[k], mx[k], last[k] }'
  fi
  printf '\n'
  return 0
}

# Байты в человекочитаемое (KiB/MiB/GiB).
human_bytes() {
  awk -v b="$1" 'BEGIN{
    if (b+0 == 0) { print "0"; exit }
    split("B KiB MiB GiB TiB", u, " "); i=1
    while (b>=1024 && i<5) { b/=1024; i++ }
    printf "%.2f %s", b, u[i]
  }'
}

# --- Справочные показатели «под потребность» (в all не входят) ---
# cpus, uptime, ram-total, swap-total, disk-size.
do_info() {
  local key="$1" expr="$2" title="$3" unit="$4"
  want "$key" || return 0
  local rows
  # Запрос идёт с time-флагами (range), поэтому берём последнее значение ряда.
  rows="$(gcx metrics query -d "$DS_UID" "$expr" "${time_args[@]}" -o json 2>/dev/null \
    | jq -r '.data.result[]? | "\(.metric.instance)\t\(.values[-1][1] // .value[1])"')"
  printf '## %s\n' "$title"
  if [[ -z "$rows" ]]; then
    printf '    нет данных\n\n'
    return 0
  fi
  if [[ "$unit" == "bytes" ]]; then
    printf '%s\n' "$rows" | while IFS=$'\t' read -r ins v; do
      printf '    %-44s %s\n' "$ins" "$(human_bytes "$v")"
    done
  elif [[ "$unit" == "seconds" ]]; then
    printf '%s\n' "$rows" | while IFS=$'\t' read -r ins v; do
      printf '    %-44s %s\n' "$ins" "$(human_dur "$v")"
    done
  else
    printf '%s\n' "$rows" | awk -F'\t' '{ printf "    %-44s %s\n", $1, $2 }'
  fi
  printf '\n'
  return 0
}

human_dur() {
  awk -v s="$1" 'BEGIN{
    s=int(s+0); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60)
    if (d>0) printf "%dd %dh %dm", d, h, m
    else if (h>0) printf "%dh %dm", h, m
    else printf "%dm", m
  }'
}

echo "Окно: ${SINCE:-$FROM..${TO:-now}}, шаг $STEP, метрика: $METRIC"
echo

do_cpu
do_metric ram  "$EXPR_RAM"  "RAM %"
do_swap
do_metric disk "$EXPR_DISK" "Disk %"
do_net
do_info cpus        "$EXPR_CPUS"       "CPU (число ядер)" "" 
do_info uptime      "$EXPR_UPTIME"     "Uptime"           seconds
do_info ram-total   "$EXPR_RAM_TOTAL"  "RAM всего"        bytes
do_info swap-total  "$EXPR_SWAP_TOTAL" "Swap всего"       bytes
do_info disk-size   "$EXPR_DISK_SIZE"  "Disk / (размер)"  bytes
