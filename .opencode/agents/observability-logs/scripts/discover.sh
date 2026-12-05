#!/usr/bin/env bash
# [AI] discover.sh — вводный скрипт агента логов: что вообще есть в Loki.
# Точка входа для исследований и сужения фильтров.
#
#   DATASOURCES — Loki-датасорсы (name|uid|type|url|default);
#   LABELS      — каждая метка и каждое её значение отдельной строкой
#                 (label=value) — готовые фильтры. Ровно:
#                 for l in $(gcx logs labels); gcx logs labels --label $l.
#
# `gcx logs labels` не принимает время: это глобальный список меток Loki, он
# один и тот же для любого окна. Флаги --since/--from оставлены для единого
# интерфейса, но на LABELS не влияют.
#
# Никаких sum by / счётчиков: только перечень фильтров. Объём и уровни —
# в breakdown.sh.
#
# Использование:
#   discover.sh                        # последний час
#   discover.sh --since 24h            # окно
#   discover.sh --from 2026-12-02T13:03:25Z --to 2026-12-02T15:30:51Z
#   discover.sh --ds UID               # конкретный Loki-датасорс
#   discover.sh --json                 # машинный вывод
#
# Флаги:
#   --since DUR     окно «назад» от now (по умолчанию 1h)
#   --from T        начало интервала (альтернатива --since)
#   --to T          конец интервала (по умолчанию now)
#   --ds NAME|UID   Loki-датасорс (по умолчанию — все Loki)
#   --json          машинный вывод
#   -h, --help      эта справка
#
# Время — UTC. Вывод — плоские строки «поле|поле» с шапкой "# fields:";
# строки можно накрыть "| sort | uniq".
set -euo pipefail

PROG="$(basename "$0")"

JSON=0
SINCE=""
FROM=""
TO=""
DS_ARG=""

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

die() { local c="${1:-2}"; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$c"; }
need_bins() {
  command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
  command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --since) SINCE="${2:-}"; shift 2 ;;
    --from)  FROM="${2:-}";  shift 2 ;;
    --to)    TO="${2:-}";    shift 2 ;;
    --ds|--uid) DS_ARG="${2:-}"; shift 2 ;;
    --json)  JSON=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

need_bins
if [[ -n "$FROM" && -n "$SINCE" ]]; then die 2 "--from и --since взаимоисключающи"; fi
[[ -z "$FROM" && -z "$SINCE" ]] && SINCE="1h"
WINDOW_LABEL="$([[ -n "$SINCE" ]] && printf 'последние %s' "$SINCE" || printf '%s .. %s' "$FROM" "${TO:-now}")"

# --- датасорсы --------------------------------------------------------------
DS_LIST="$(gcx datasources list -o json 2>/dev/null \
  | jq -s 'map(select(has("datasources")))|last|.datasources // []')"
if [[ -n "$DS_ARG" ]]; then
  LOKI_DS="$(printf '%s' "$DS_LIST" \
    | jq -c --arg q "$DS_ARG" '[.[] | select(.type=="loki") | select(.uid==$q or .name==$q)]')"
else
  LOKI_DS="$(printf '%s' "$DS_LIST" | jq -c '[.[] | select(.type=="loki")]')"
fi
[[ "$(printf '%s' "$LOKI_DS" | jq 'length')" != "0" ]] || die 4 "Loki-датасорс не найден"

# --- сбор -------------------------------------------------------------------
LABEL_NDJSON=""
STREAM_NDJSON=""
WARNINGS='[]'

while IFS= read -r ds; do
  uid="$(printf '%s' "$ds" | jq -r '.uid')"
  name="$(printf '%s' "$ds" | jq -r '.name')"

  # LABELS: одна строка = одно значение, формат label=value.
  labels_out="$(gcx logs labels -d "$uid" -o json 2>/dev/null \
    | jq -s 'map(select(has("data")))|last // {}')"
  if [[ "$(printf '%s' "$labels_out" | jq -r '.status // empty')" == "success" ]]; then
    while IFS= read -r lb; do
      [[ -z "$lb" ]] && continue
      while IFS= read -r v; do
        [[ -z "$v" ]] && continue
        LABEL_NDJSON+="$(jq -cn --arg l "$lb" --arg v "$v" \
          '{f:($l + "=" + $v)}')
"
      done < <(gcx logs labels -d "$uid" --label "$lb" -o json 2>/dev/null \
        | jq -s 'map(select(has("data")))|last // {}' | jq -r '.data[]?')
    done < <(printf '%s' "$labels_out" | jq -r '.data[]?')
  else
    WARNINGS="$(printf '%s' "$WARNINGS" | jq -c --arg ds "$name" --arg uid "$uid" \
      '. + [{ds:$ds,uid:$uid,error:"labels не удались"}]')"
  fi

done < <(printf '%s' "$LOKI_DS" | jq -c '.[]')

# --- JSON -------------------------------------------------------------------
if [[ "$JSON" == "1" ]]; then
  jq -n --arg window "$WINDOW_LABEL" --argjson w "$WARNINGS" \
      --argjson ds "$LOKI_DS" \
      --slurpfile labels <(printf '%s' "$LABEL_NDJSON" | jq -s '.') \
    '{window:$window, datasources:$ds,
      labels:($labels[0]//[]), warnings:$w}'
  exit 0
fi

# --- человеческий вывод -----------------------------------------------------
echo "# окно: $WINDOW_LABEL  (UTC)"

echo
echo "# DATASOURCES"
echo "# fields: name|uid|type|url|default"
printf '%s' "$LOKI_DS" | jq -r '
  .[] | [ .name, .uid, .type, (.url // "-"),
          (if .default then "yes" else "no" end) ] | join("|")'

if [[ "$(printf '%s' "$WARNINGS" | jq 'length')" != "0" ]]; then
  echo
  echo "# WARNINGS"
  echo "# fields: ds|uid|error"
  printf '%s' "$WARNINGS" | jq -r '.[] | "\(.ds)|\(.uid)|\(.error)"'
fi

echo
echo "# LABELS  (метка=значение — готовые фильтры label=value)"
echo "# fields: label=value"
if [[ -n "$LABEL_NDJSON" ]]; then
  printf '%s' "$LABEL_NDJSON" | jq -r '.f' | sort -u
fi
