#!/usr/bin/env bash
# [AI] DRAFT (независимый). Сырые строки логов в компактном виде:
#   <метки стрима>|<сырая строка>
# Метки выводятся в порядке service_name|container|job|… (только те, что есть
# у стрима), затем тело строки как есть. JSON от gcx наружу не отдаётся —
# он только транспорт внутри.
#
# Зачем: агенту нужно ЧИТАТЬ логи, но `-o json`/`-o table` раздувают контекст
# (200 строк ≈ 128/472 КБ). Здесь на выходе — только метки и тело, без
# metadata, без DETAILS.
#
# Использование:
#   lines.sh -f '{service_name="ollama"}' --since 15m --limit 30
#   lines.sh -f '{service_name=~".+"} | detected_level="error"' --since 24h --limit 20
#   lines.sh -f '{service_name="grafana"}' --grep 'manifest' --since 1h --limit 10
#   lines.sh -f '{service_name="ollama"}' --from 2026-12-02T13:49:00Z --to 2026-12-02T13:58:00Z --limit 50
#   lines.sh -f '{service_name="ollama"}' --since 15m --ts --limit 30
#
# Флаги:
#   -f, --filter SEL   LogQL-фильтр (обязателен): селектор {…} + пайплайн.
#       --grep RE      Добавить фильтр по телу строки (|~ RE).
#   -n, --limit N      Сколько строк (по умолчанию 30).
#       --time DUR     окно «назад» от now (синоним --since; по умолчанию 1h)
#       --since DUR    окно «назад» от now
#       --from T       начало интервала (альтернатива --since)
#       --to T         конец интервала
#       --label L1,L2  Метки для префикса: строго эти, в этом порядке. Без
#                      флага вывод — голые сырые строки, без префиксов.
#                      Значения бери из discover.sh (LABELS).
#       --ts           Префикс времени Loki (MM-DD HH:MM:SS) перед метками.
#       --ds NAME|UID  Loki-датасорс UID (по умолчанию — первый Loki)
#       --json         машинный вывод: [{time,labels,line}]
#   -h, --help         эта справка
#
# Время — UTC.
set -euo pipefail

PROG="$(basename "$0")"
DS_UID="${LOKI_DATASOURCE_UID:-}"
FILTER=""
GREP=""
LIMIT=30
SINCE=""
FROM=""
TO=""
LABEL_ORDER=""
TS=0
JSON=0

die() { local c="${1:-2}"; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$c"; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -f|--filter) FILTER="${2:-}"; shift 2 ;;
    --grep)      GREP="${2:-}"; shift 2 ;;
    -n|--limit)  LIMIT="${2:-}"; shift 2 ;;
    --time|--since) SINCE="${2:-}"; shift 2 ;;
    --from)      FROM="${2:-}"; shift 2 ;;
    --to)        TO="${2:-}"; shift 2 ;;
    --label)     LABEL_ORDER="${2:-}"; shift 2 ;;
    --ts)        TS=1; shift ;;
    --ds|--uid)  DS_UID="${2:-}"; shift 2 ;;
    --json)      JSON=1; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"

# Фильтр обязателен: без него агент вываливает весь Loki.
[[ -n "$FILTER" ]] || die 2 "укажи -f '{…}' — фильтр обязателен, напр. -f '{service_name=\"ollama\"}'"
[[ "$FILTER" == \{* ]] || die 2 "-f должен начинаться с селектора {…}, получено: $FILTER"
[[ -n "$FROM" && -n "$SINCE" ]] && die 2 "--from и --since взаимоисключающи"
[[ -z "$FROM" && -z "$SINCE" ]] && SINCE="1h"
[[ "$LIMIT" =~ ^[0-9]+$ ]] || die 2 "--limit: целое число"

# Склеиваем пайплайн: фильтр + опциональный grep по телу.
EXPR="$FILTER"
[[ -n "$GREP" ]] && EXPR="$EXPR |~ $(printf '%s' "$GREP" | jq -Rr @json)"
# ORDER-нормализация: убираем пробелы.
LABEL_ORDER="$(printf '%s' "$LABEL_ORDER" | tr -d ' ')"

if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[]? | select(.type=="loki")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Loki-датасорс не найден (--ds или LOKI_DATASOURCE_UID)"

if [[ -n "$SINCE" ]]; then
  TARGS=(--since "$SINCE"); WIN="последние $SINCE"
else
  TARGS=(--from "$FROM"); [[ -n "$TO" ]] && TARGS+=(--to "$TO")
  WIN="$FROM .. ${TO:-now}"
fi

json="$(gcx logs query "$EXPR" -d "$DS_UID" -o json "${TARGS[@]}" --limit "$LIMIT" 2>/dev/null)" \
  || die 5 "запрос логов не удался"

# --- машинный вывод ---------------------------------------------------------
if [[ "$JSON" == "1" ]]; then
  printf '%s' "$json" | jq --arg order "$LABEL_ORDER" '
    [ .data.result[]? as $s
      | $s.stream as $stream
      | $s.values[]?
      | {time: ((.timestamp|tonumber)/1000000000|floor|strftime("%m-%d %H:%M:%S")),
         labels: $stream,
         line: .line} ]'
  exit 0
fi

# --- компактный вывод -------------------------------------------------------
# Без --label — голые сырые строки. С --label — префикс из указанных меток.
# --ts добавляет время впереди.
printf '%s' "$json" | jq -r --arg order "$LABEL_ORDER" --argjson ts "$TS" '
  ($order|split(",")|map(select(length>0))) as $keys
  | .data.result[]? as $s
  | $s.stream as $stream
  | $s.values[]?
  | ( (if $ts==1 then [((.timestamp|tonumber)/1000000000|floor|strftime("%m-%d %H:%M:%S"))] else [] end)
      + [ $keys[] | ($stream[.] // "") ]
      + [ .line ] )
  | join("|")'
