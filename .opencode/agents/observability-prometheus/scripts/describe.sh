#!/usr/bin/env bash
# [AI] describe.sh — паспорт метрики Prometheus: тип, help, имена лейблов.
# Лёгкий: не считает кардинальность и не тянет значения по умолчанию —
# на проде это тяжёлые операции (таймаут). Значения — только по явному --values.
#
# Нейтральный, без привязки к node_exporter.
#
# Почему так:
#   * тип/help — metadata, дёшево, один вызов;
#   * имена лейблов — labels без значений, дёшево;
#   * `count by (label)` по каждому лейблу и `labels --label X` тянут полный
#     скан серий → на проде с container_id×980, __name__×3500 это таймаут.
#   * поэтому значения и их число — только по одной метке и по запросу.
#
# Использование:
#   describe.sh node_cpu_seconds_total
#   describe.sh node_cpu_seconds_total --selector '{job="node"}'
#   describe.sh http_requests_latency --values path     # значения ОДНОГО лейбла
#   describe.sh node_load1 --json
#
# Флаги:
#       --selector SEL   Сузить до серии (по умолчанию вся метрика как имя).
#       --values LABEL   Показать значения одного лейбла (осознанно, дорого).
#       --ds NAME|UID    Prometheus-датасорс (по умолчанию — первый Prometheus).
#       --json           машинный вывод.
#   -h, --help           эта справка.
set -euo pipefail

PROG="$(basename "$0")"
DS_UID="${PROM_DATASOURCE_UID:-}"
METRIC=""
SELECTOR=""
VALUES=""
JSON=0

die() { local c="${1:-2}"; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$c"; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --selector) SELECTOR="${2:-}"; shift 2 ;;
    --values)   VALUES="${2:-}"; shift 2 ;;
    --ds|--uid) DS_UID="${2:-}"; shift 2 ;;
    --json)     JSON=1; shift ;;
    -h|--help)  usage; exit 0 ;;
    -*)         die 2 "неизвестный флаг: $1 (см. --help)" ;;
    *)          METRIC="$1"; shift ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"
[[ -n "$METRIC" ]] || die 2 "укажи метрику: describe.sh <metric>"

if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -s 'map(select(has("datasources")))|last|.datasources // []' \
    | jq -r '[.[] | select(.type=="prometheus")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Prometheus-датасорс не найден (--ds или PROM_DATASOURCE_UID)"

# metadata: тип и help (дёшево).
meta="$(gcx metrics metadata -d "$DS_UID" --metric "$METRIC" -o json 2>/dev/null \
  | jq -s 'map(select(has("data")))|last // {}')"
mtype="$(printf '%s' "$meta" | jq -r --arg m "$METRIC" '.data[$m][0].type // "unknown"')"
mhelp="$(printf '%s' "$meta" | jq -r --arg m "$METRIC" '.data[$m][0].help // ""')"

# У гистограмм/сводок нет серии с базовым именем — только суффиксы.
probe="$METRIC"
extra=""
case "$mtype" in
  histogram) probe="${METRIC}_bucket"; extra="_bucket/_count/_sum";;
  summary)   probe="${METRIC}_sum";    extra="_count/_sum";;
esac

# Имена лейблов — labels без значений (дёшево, только имена).
labels="$(gcx metrics labels -d "$DS_UID" --metric "$probe" -o json 2>/dev/null \
  | jq -s 'map(select(has("data")))|last // {}' | jq -c '[.data[]? | select(. != "__name__")]')"
[[ -n "$labels" && "$labels" != "null" ]] || labels='[]'

# Значения одного лейбла — только по явному --values (дорого на проде).
vals='[]'
if [[ -n "$VALUES" ]]; then
  vals="$(gcx metrics labels -d "$DS_UID" --metric "$probe" --label "$VALUES" -o json 2>/dev/null \
    | jq -s 'map(select(has("data")))|last // {}' | jq -c '[.data[]?]')"
  [[ -n "$vals" ]] || vals='[]'
fi

if [[ "$JSON" == "1" ]]; then
  jq -n --arg name "$METRIC" --arg type "$mtype" --arg help "$mhelp" --arg extra "$extra" \
    --argjson labels "$labels" --arg vlabel "$VALUES" --argjson vals "$vals" \
    '{name:$name, type:$type, help:$help, series_metric:$extra, labels:$labels}
     + (if $vlabel=="" then {} else {values_label:$vlabel, values:$vals} end)'
  exit 0
fi

echo "# METRIC: $METRIC"
echo "# type:   $mtype"
[[ -n "$mhelp" ]] && echo "# help:   $mhelp"
[[ -n "$extra" ]] && echo "# series: derived from ${METRIC}${extra}"
echo "# labels: $(printf '%s' "$labels" | jq -r 'join(", ")')"

if [[ -n "$VALUES" ]]; then
  echo
  echo "# VALUES of '$VALUES'"
  printf '%s' "$vals" | jq -r '.[]'
fi