#!/usr/bin/env bash
# [AI] Логи из Loki через gcx с фильтром по уровню и времени.
#
# Зачем: получить логи одного/нескольких/всех сервисов с заданным уровнем
#        (==, >=, !=) за последние X времени или за явный интервал.
# Зависимости: gcx (настроенный контекст Grafana), jq.
#
# Уровень берётся из structured metadata `detected_level` (Loki его выставляет
# сам, независимо от формата строки лога).
#
# Использование:
#   loki-logs.sh -s loki -l error                 # ошибки сервиса loki
#   loki-logs.sh -l warn --op ge --since 30m      # все сервисы, >= warn
#   loki-logs.sh -s loki -s grafana -l info       # несколько сервисов
#   loki-logs.sh -l error --op ne                 # всё, кроме error
#   loki-logs.sh --from 2026-12-03T20:00:00Z --to 2026-12-03T21:00:00Z
#
# Опции:
#   -s, --service NAME   Сервис (можно повторять). Без него — все сервисы.
#   -l, --level LEVEL    Уровень: trace|debug|info|warn|error|fatal|critical
#       --op OP          Сравнение: eq(==) | ge(>=) | ne(!=). По умолчанию eq.
#       --since DUR      Окно «назад» от now (30m, 1h, 7d). По умолчанию 1h.
#       --from TIME      Начало интервала (RFC3339 или unix). Альтернатива --since.
#       --to TIME        Конец интервала. По умолчанию now.
#       --limit N        Максимум строк (0 — дефолт Loki). По умолчанию дефолт gcx.
#       --format FMT     raw|csv|json|table. По умолчанию raw (кратко -o).
#       --uid UID        Явный UID Loki-датасорса.
#
# Коды выхода:
#   0 — успех
#   2 — неверные аргументы
#   3 — нет gcx или jq
#   4 — не найден Loki-датасорс
#   5 — ошибка запроса к Loki
set -euo pipefail

PROG="$(basename "$0")"

# Порядок уровней для оператора >=.
LEVELS=(trace debug info warn error fatal critical)

DS_UID="${LOKI_DATASOURCE_UID:-}"
SERVICES=()
LEVEL=""
OP="eq"
SINCE=""
FROM=""
TO=""
LIMIT=""
FORMAT="raw"

die() {
  local code="$1"; shift
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit "$code"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -s|--service) SERVICES+=("${2:-}"); shift 2 ;;
    -l|--level)   LEVEL="${2:-}"; shift 2 ;;
    --op)         OP="${2:-}"; shift 2 ;;
    --since)      SINCE="${2:-}"; shift 2 ;;
    --from)       FROM="${2:-}"; shift 2 ;;
    --to)         TO="${2:-}"; shift 2 ;;
    --limit)      LIMIT="${2:-}"; shift 2 ;;
    -o|--format)  FORMAT="${2:-}"; shift 2 ;;
    --uid)        DS_UID="${2:-}"; shift 2 ;;
    -h|--help)    sed -n '2,34p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"

# Нормализуем уровень и проверяем, что он известен.
if [[ -z "$LEVEL" ]]; then
  die 2 "укажи уровень: -l/--level <${LEVELS[*]}>"
fi
LEVEL="${LEVEL,,}"
level_ok=0
for l in "${LEVELS[@]}"; do [[ "$l" == "$LEVEL" ]] && level_ok=1; done
[[ "$level_ok" == 1 ]] || die 2 "неизвестный уровень: $LEVEL (допустимо: ${LEVELS[*]})"

# Нормализуем оператор сравнения.
case "$OP" in
  eq|"==") OP="eq" ;;
  ge|">=") OP="ge" ;;
  ne|"!=") OP="ne" ;;
  *) die 2 "неизвестный оператор: $OP (eq|ge|ne или == | >= | !=)" ;;
esac

# --from и --since взаимоисключающи; по умолчанию смотрим последний час.
if [[ -n "$FROM" && -n "$SINCE" ]]; then
  die 2 "--from и --since взаимоисключающи"
fi
if [[ -z "$FROM" && -z "$SINCE" ]]; then
  SINCE="1h"
fi

# Собираем селектор стримов. Без --service — все сервисы.
sel_escape() { printf '%s' "$1" | sed 's/[][\\.^$*+?(){}|]/\\&/g'; }
if [[ ${#SERVICES[@]} -eq 0 ]]; then
  SELECTOR='{service_name=~".+"}'
elif [[ ${#SERVICES[@]} -eq 1 ]]; then
  SELECTOR="{service_name=\"$(sel_escape "${SERVICES[0]}")\"}"
else
  esc=""
  for s in "${SERVICES[@]}"; do
    esc+="$(sel_escape "$s")|"
  done
  esc="${esc%|}"
  SELECTOR="{service_name=~\"$esc\"}"
fi

# Фильтр по уровню через structured metadata detected_level.
case "$OP" in
  eq) LEVEL_FILTER="detected_level=\"$LEVEL\"" ;;
  ne) LEVEL_FILTER="detected_level!=\"$LEVEL\"" ;;
  ge)
    idx=-1
    for i in "${!LEVELS[@]}"; do [[ "${LEVELS[$i]}" == "$LEVEL" ]] && idx="$i"; done
    set=()
    for ((i=idx; i<${#LEVELS[@]}; i++)); do set+=("${LEVELS[$i]}"); done
    joined="$(IFS='|'; echo "${set[*]}")"
    LEVEL_FILTER="detected_level=~\"$joined\""
    ;;
esac

EXPR="$SELECTOR | $LEVEL_FILTER"

# Если UID не задан — резолвим первый Loki-датасорс из Grafana.
if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[] | select(.type == "loki")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Loki-датасорс не найден (задай --uid или LOKI_DATASOURCE_UID)"

# Собираем аргументы запроса. Полезный вывод gcx → stdout.
args=(logs query "$EXPR" -d "$DS_UID" -o "$FORMAT")
if [[ -n "$SINCE" ]]; then
  args+=(--since "$SINCE")
else
  args+=(--from "$FROM")
  [[ -n "$TO" ]] && args+=(--to "$TO")
fi
[[ -n "$LIMIT" ]] && args+=(--limit "$LIMIT")

gcx "${args[@]}"
