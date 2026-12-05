#!/usr/bin/env bash
# [AI] _lib.sh — общая часть скриптов агента логов. Не запускается напрямую.
#
# Скрипт-клиент (filters.sh, metrics.sh, logs.sh) подключает библиотеку и
# получает: резолв Loki-датасорса, окно времени, сборку LogQL (селектор,
# фильтры строки, уровень), обёртки gcx и рендеринг сводок.
#
# Клиент до вызова функций задаёт:
#   DS_UID, SERVICES[], LEVEL, OP, GREP[], GREP_NOT[],
#   SINCE, FROM, TO, DEFAULT_SINCE, FORMAT, LIMIT, OUTPUT, BY_LABEL, TOP.
#
# Время: всё в UTC, как отдаёт Loki; локальная зона не применяется.

set -euo pipefail

LEVELS=(trace debug info warn error fatal critical)

# --- мелкие утилиты ---------------------------------------------------------

die() {
  local code="$1"; shift
  printf '%s: %s\n' "${PROG:-script}" "$*" >&2
  exit "$code"
}

need_bins() {
  command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
  command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"
}

# Экранирование значения для LogQL-строки в кавычках.
logql_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

# Печатает блок комментариев из шапки скрипта: со строки 2 до строки перед
# `set -euo pipefail`. Используется как --help.
print_usage() {
  local file="$1" end
  end="$(grep -n '^set -euo' "$file" | head -1 | cut -d: -f1)"
  [[ -n "$end" ]] || end="$(wc -l <"$file")"
  sed -n "2,$((end - 1))p" "$file" | sed 's/^# \{0,1\}//'
}

# Нормализация уровня: пустой — ок; неизвестный — ошибка.
check_level() {
  [[ -z "${LEVEL:-}" ]] && return 0
  LEVEL="$(printf '%s' "$LEVEL" | tr '[:upper:]' '[:lower:]')"
  local l
  for l in "${LEVELS[@]}"; do [[ "$l" == "$LEVEL" ]] && return 0; done
  die 2 "неизвестный уровень: $LEVEL (допустимо: ${LEVELS[*]})"
}

# Нормализация оператора уровня (eq/ge/ne).
check_op() {
  case "${OP:-eq}" in
    eq|"==") OP="eq" ;;
    ge|">=") OP="ge" ;;
    ne|"!=") OP="ne" ;;
    *) die 2 "неизвестный оператор: $OP (eq|ge|ne или == | >= | !=)" ;;
  esac
}

# --- датасорс и время -------------------------------------------------------

resolve_ds() {
  [[ -n "${DS_UID:-}" ]] && return 0
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[]? | select(.type == "loki")][0].uid // empty')"
  [[ -n "$DS_UID" ]] || die 4 "Loki-датасорс не найден (задай --ds/--uid или LOKI_DATASOURCE_UID)"
}

normalize_time() {
  if [[ -n "${FROM:-}" && -n "${SINCE:-}" ]]; then
    die 2 "--from и --since взаимоисключающи"
  fi
  if [[ -z "${FROM:-}" && -z "${SINCE:-}" ]]; then
    SINCE="${DEFAULT_SINCE:-24h}"
  fi
}

# Человекочитаемое окно для заголовков.
window_label() {
  if [[ -n "${SINCE:-}" ]]; then
    printf 'последние %s' "$SINCE"
  else
    printf '%s .. %s' "$FROM" "${TO:-now}"
  fi
}

# Длительность окна в секундах как LogQL-интервал (для [..] в count_over_time).
range_interval() {
  if [[ -n "${SINCE:-}" ]]; then printf '%s' "$SINCE"; return; fi
  local a b
  a="$(date -u -d "$FROM" +%s 2>/dev/null)" || die 2 "не разобрать --from: $FROM"
  b="$(date -u -d "${TO:-now}" +%s 2>/dev/null)" || die 2 "не разобрать --to: ${TO:-now}"
  printf '%ds' "$(( b - a ))"
}

# Мгновенный/точечный count_over_time за окно. При --since — обычный instant
# (точно); при явном --from/--to — оценка в конце окна (--to), чтобы [..]
# покрыл ровно [from,to], а не последний бакет range-запроса.
count_json() {   # $1 — готовая метрика LogQL с count_over_time
  local expr="$1"
  if [[ -n "${SINCE:-}" ]]; then
    loki_metrics "$expr"
  else
    loki_metrics "$expr" --from "${TO:-now}" --to "${TO:-now}"
  fi
}

# Достаёт скаляр из одиночной серии count_json (vector или matrix).
count_scalar() {
  local json="$1"
  jq -r '[.data.result[]?
      | ((if .value then .value[1] else (.values[-1][1] // "0") end)|tonumber)]
      | add // 0' <<<"$json"
}

# Печатает флаги времени для gcx одной строкой (для $( )). Значения времени
# и длительностей не содержат пробелов, поэтому word-splitting безопасен.
time_flags_args() {
  if [[ -n "${SINCE:-}" ]]; then
    printf -- '--since %s' "$SINCE"
  else
    printf -- '--from %s' "$FROM"
    [[ -n "${TO:-}" ]] && printf -- ' --to %s' "$TO"
  fi
}

# --- сборка LogQL -----------------------------------------------------------

SERVICES=()
GREP=()
GREP_NOT=()
IGNORE_CASE=0

build_selector() {
  local n=${#SERVICES[@]}
  if [[ $n -eq 0 ]]; then
    SELECTOR='{service_name=~".+"}'
  elif [[ $n -eq 1 ]]; then
    SELECTOR="{service_name=\"$(logql_escape "${SERVICES[0]}")\"}"
  else
    local esc="" s
    for s in ${SERVICES[@]+"${SERVICES[@]}"}; do
      esc+="$(logql_escape "$s")|"
    done
    SELECTOR="{service_name=~\"${esc%|}\"}"
  fi
}

build_level_filter() {
  LEVEL_FILTER=""
  [[ -z "${LEVEL:-}" ]] && return 0
  case "$OP" in
    eq) LEVEL_FILTER="detected_level=\"$LEVEL\"" ;;
    ne) LEVEL_FILTER="detected_level!=\"$LEVEL\"" ;;
    ge)
      local idx=-1 i
      for i in "${!LEVELS[@]}"; do
        [[ "${LEVELS[$i]}" == "$LEVEL" ]] && idx="$i"
      done
      local -a set=()
      for ((i=idx; i<${#LEVELS[@]}; i++)); do set+=("${LEVELS[$i]}"); done
      local joined; joined="$(IFS='|'; echo "${set[*]}")"
      LEVEL_FILTER="detected_level=~\"$joined\""
      ;;
  esac
}

build_line_filters() {
  LINE_FILTERS=""
  local re prefix=""
  [[ "${IGNORE_CASE:-0}" == "1" ]] && prefix="(?i)"
  for re in ${GREP[@]+"${GREP[@]}"}; do
    LINE_FILTERS+=" |~ \"${prefix}$(logql_escape "$re")\""
  done
  for re in ${GREP_NOT[@]+"${GREP_NOT[@]}"}; do
    LINE_FILTERS+=" !~ \"${prefix}$(logql_escape "$re")\""
  done
}

# Итоговый LogQL: селектор + фильтры строки + фильтр уровня.
build_logql() {
  build_selector
  build_level_filter
  build_line_filters
  LOGQL="$SELECTOR$LINE_FILTERS"
  [[ -n "$LEVEL_FILTER" ]] && LOGQL+=" | $LEVEL_FILTER"
  return 0
}

# Для запросов метрик: LogQL-селектор с фильтрами строк/уровня (применяются
# внутри range-интервала [..] у count_over_time).
pipeline_selector() {
  build_level_filter
  build_line_filters
  build_selector
  local sel="$SELECTOR$LINE_FILTERS"
  [[ -n "$LEVEL_FILTER" ]] && sel+=" | $LEVEL_FILTER"
  printf '%s' "$sel"
}

# --- обёртки gcx ------------------------------------------------------------

loki_metrics() {
  local expr="$1"; shift
  gcx logs metrics -d "$DS_UID" "$expr" -o json "$@" 2>/dev/null
}

loki_query_json() {
  local expr="$1"; shift
  gcx logs query "$expr" -d "$DS_UID" -o json "$@" 2>/dev/null
}

# --- рендеринг --------------------------------------------------------------

# Печатает массив строк: JSON-массив (--json) или по строке.
emit_lines() {
  if [[ "${OUTPUT:-text}" == "json" ]]; then
    if [[ $# -eq 0 ]]; then echo '[]'; else printf '%s\n' "$@" | jq -R . | jq -s .; fi
  else
    [[ $# -gt 0 ]] && printf '%s\n' "$@"
  fi
  return 0
}

# Метрика по метке: печатает "count<TAB>label" и ИТОГО. $1 — JSON instant
# (vector) или range (matrix: берётся последнее значение серии).
render_counts() {
  local json="$1" label="${BY_LABEL:-service_name}" total
  total="$(jq -r '[.data.result[]? | (if .value then .value[1] else (.values[-1][1] // "0") end)|tonumber] | add // 0' <<<"$json")"
  jq -r --arg l "$label" \
    '.data.result[]?
     | ((if .value then .value[1] else (.values[-1][1] // "0") end)|tonumber) as $v
     | "\($v)\t\(.metric[$l] // "?")"' <<<"$json" \
    | sort -rn \
    | awk -F'\t' '{printf "%8d  %s\n", $1, $2}'
  echo "----------"
  printf '%8d  ИТОГО\n' "$total"
}

# Динамика по шагам из matrix JSON. $1 — JSON range.
render_timeline() {
  local json="$1" label="${BY_LABEL:-service_name}"
  jq -r --arg l "$label" \
    '.data.result[]? | .metric[$l] as $k | .values[]?
     | select((.[1]|tonumber) > 0)
     | "\(.[0]|tonumber|strftime("%m-%d %H:%M"))\t\(.[1])\t\($k)"' <<<"$json" \
    | sort -t$'\t' -k3,3 -k1,1 \
    | awk -F'\t' '{printf "%s  %8d  %s\n", $1, $2, $3}'
}

# Группирует строки streams-JSON в топ сообщений (JSON-массив объектов
# {message,count,share,first,last}). Нормализует сообщение (ANSI, времена, hex,
# числа -> N), чтобы одинаковые по смыслу строки сливались.
group_messages() {
  jq -c --argjson top "${TOP:-10}" '
    [ .data.result[]?.values[]?
      | {ts: (.timestamp|tonumber), line: (.line // "")} ]
    | (length) as $total
    | map(. + {msg: (.line
        | gsub("\\u001b\\[[0-9;]*m";"")
        | gsub("[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9:.,]+Z?";"")
        | gsub("[0-9a-f]{12,}";"H")
        | gsub("[0-9]+";"N")
        | (fromjson? // .)
        | if type=="object" then (.message // .msg // tostring) else . end)})
    | group_by(.msg)
    | map({message: .[0].msg, count: length,
           share: (((length)*1000/($total|if .>0 then . else 1 end)|round)/10),
           first: ((map(.ts)|min)/1000000000|strftime("%m-%d %H:%M")),
           last:  ((map(.ts)|max)/1000000000|strftime("%m-%d %H:%M"))})
    | sort_by(-.count) | .[0:$top]'
}

# Текстовая печать топа из результата group_messages.
render_top() {
  jq -r '.[] | "\(.count)\t\(.share)\t\(.first)\t\(.last)\t\(.message)"' \
    | awk -F'\t' '{ printf "%8d  %5s%%  %s..%s\n            %s\n", $1, $2, $3, $4, $5 }'
}
