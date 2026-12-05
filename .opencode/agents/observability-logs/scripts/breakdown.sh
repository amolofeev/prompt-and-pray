#!/usr/bin/env bash
# [AI] DRAFT (независимый). Разрез логов: время — только фильтр, -f —
# произвольный LogQL, --by — ОСЬ Y. Ось X всегда уровень лога (detected_level).
#
# Ядро запроса:
#   sum by (<--by>, detected_level) (count_over_time(<--filter> [<интервал>]))
#
# Время осью не является — только окно фильтрации (--time/--since/--from/--to).
#
# Использование:
#   breakdown.sh --time 6h -f '{service_name=~".+"}' -by service_name
#   breakdown.sh --time 24h -f '{service_name=~".+"} | detected_level="error"' -by service_name
#   breakdown.sh --time 6h -f '{service_name=~".+"}' -by job
#   breakdown.sh --from 2026-12-02T13:03:25Z --to 2026-12-02T15:30:51Z -by service_name
#   breakdown.sh --time 6h -by service_name --long
#   breakdown.sh --time 6h -by service_name --json
#
# Флаги:
#   -f, --filter SEL   LogQL-фильтр: селектор {…} и, опционально, пайплайн
#                      (| label="v", |~ "re"). По умолчанию '{service_name=~".+"}'.
#   -b, -by, --by L    Ось Y: метка-сущность. По умолчанию service_name.
#       --time DUR     окно «назад» от now (синоним --since; по умолчанию 6h)
#       --since DUR    окно «назад» от now
#       --from T       начало интервала (альтернатива --since)
#       --to T         конец интервала (по умолчанию now)
#       --ds NAME|UID  Loki-датасорс (по умолчанию — первый Loki)
#       --long         длинный формат (плоские строки)
#       --json         машинный вывод
#   -h, --help         эта справка
#
# Время — UTC.
set -euo pipefail

PROG="$(basename "$0")"
DS_UID="${LOKI_DATASOURCE_UID:-}"
FILTER='{service_name=~".+"}'
BY="service_name"
LEVEL_LABEL="detected_level"
SINCE=""
FROM=""
TO=""
LONG=0
JSON=0

die() { local c="${1:-2}"; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$c"; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -f|--filter)  FILTER="${2:-}"; shift 2 ;;
    -b|-by|--by)  BY="${2:-}"; shift 2 ;;
    --time|--since) SINCE="${2:-}"; shift 2 ;;
    --from)       FROM="${2:-}"; shift 2 ;;
    --to)         TO="${2:-}"; shift 2 ;;
    --ds|--uid)   DS_UID="${2:-}"; shift 2 ;;
    --long)       LONG=1; shift ;;
    --json)       JSON=1; shift ;;
    -h|--help)    usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"
[[ -n "$FROM" && -n "$SINCE" ]] && die 2 "--from и --since взаимоисключающи"
[[ -z "$FROM" && -z "$SINCE" ]] && SINCE="6h"
[[ -n "$BY" && "$BY" != *,* ]] || die 2 "--by: ровно одна метка (ось Y)"

[[ "$FILTER" == \{* ]] || die 2 "-f должен начинаться с селектора {…}, получено: $FILTER"

if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[]? | select(.type=="loki")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Loki-датасорс не найден (--ds или LOKI_DATASOURCE_UID)"

# Секунды эпохи из ISO/RFC3339 или 'now'. Портируемо: GNU date (Linux) и
# BSD date (macOS/bash 3.2). У BSD нет `-d`, нужен `-j -f <fmt>`.
to_epoch() {
  local ts="$1" e
  if [[ -z "$ts" || "$ts" == "now" ]]; then date -u +%s; return 0; fi
  e="$(date -u -d "$ts" +%s 2>/dev/null)" && { printf '%s' "$e"; return 0; }
  e="$(date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$ts" +%s 2>/dev/null)" && { printf '%s' "$e"; return 0; }
  e="$(date -u -j -f "%Y-%m-%dT%H:%M:%S" "${ts%%Z*}" +%s 2>/dev/null)" && { printf '%s' "$e"; return 0; }
  return 1
}

# Интервал: при --since — instant (точно); при --from/--to — точка в --to,
# чтобы [..] покрыл ровно [from,to].
if [[ -n "$SINCE" ]]; then
  RANGE="$SINCE"; WIN="последние $SINCE"; TARGS=()
else
  a="$(to_epoch "$FROM")" || die 2 "не разобрать --from: $FROM"
  b="$(to_epoch "${TO:-now}")" || die 2 "не разобрать --to: ${TO:-now}"
  RANGE="$((b-a))s"; WIN="$FROM .. ${TO:-now}"
  TARGS=(--from "${TO:-now}" --to "${TO:-now}")
fi

EXPR="sum by ($BY, $LEVEL_LABEL) (count_over_time($FILTER [$RANGE]))"
json="$(gcx logs metrics -d "$DS_UID" "$EXPR" ${TARGS[@]+"${TARGS[@]}"} -o json 2>/dev/null)" \
  || die 5 "запрос не удался"

rows="$(printf '%s' "$json" | jq -c --arg by "$BY" --arg ll "$LEVEL_LABEL" '
  .data.result[]?
  | {r:(.metric[$by] // "-"), c:(.metric[$ll] // "-"),
     v:((if .value then .value[1] else (.values[-1][1] // "0") end)|tonumber)}')"

if [[ "$JSON" == "1" ]]; then
  printf '%s\n' "$rows" | jq -s '.' \
    | jq --arg by "$BY" --arg filter "$FILTER" --arg window "$WIN" \
        '{window:$window, filter:$filter, by:$by, level_label:"detected_level", cells:.}'
  exit 0
fi

echo "# $BY × detected_level  (окно: $WIN, UTC)"
echo "filter: $FILTER"
echo

if [[ "$LONG" == "1" ]]; then
  echo "# fields: $BY|level|logs"
  printf '%s\n' "$rows" | jq -r '"\(.r)|\(.c)|\(.v)"' | sort -t'|' -k1,1 -k2,2
  exit 0
fi

printf '%s\n' "$rows" | jq -s -r --arg by "$BY" '
  . as $rows
  | ([ $rows[].c ] | unique) as $cols
  | ([ $rows[].r ] | unique | sort) as $rws
  | (reduce $rows[] as $x ({}; .[($x.r)] = ((.[($x.r)] // {}) + {($x.c): $x.v}))) as $map
  | (([$by] + $cols + ["TOTAL"] | @tsv),
    ($rws[] as $r
      | ([$r] + [ $cols[] as $c | ($map[$r][$c] // 0) ]
              + [ ([ $cols[] as $c | ($map[$r][$c] // 0) ] | add) ]) | @tsv)),
    (["TOTAL"] + [ $cols[] as $c | ([ $rws[] as $r | ($map[$r][$c] // 0) ] | add) ]
               + [ ([ $rws[] as $r | [ $cols[] as $c | ($map[$r][$c] // 0) ] | add ] | add) ] | @tsv)
' | awk -F'\t' '{for(i=1;i<=NF;i++){c[NR,i]=$i; if(length($i)>w[i])w[i]=length($i)}} END{for(r=1;r<=NR;r++){for(i=1;i<=NF;i++) printf "%-*s",w[i]+2,c[r,i]; printf "\n"}}'
