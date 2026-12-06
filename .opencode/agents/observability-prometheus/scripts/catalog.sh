#!/usr/bin/env bash
# [AI] catalog.sh — каталог Prometheus: какие метрики есть и какого они типа.
# Нейтральный, без привязки к node_exporter.
#
# Зачем: чтобы сформулировать PromQL, надо знать, какие метрики существуют и
# какого они типа (counter -> rate(), histogram -> _bucket/le). Этот скрипт
# отдаёт каталог текстом, без сырого JSON и без jq руками.
#
# Лейбл в отрыве от метрики смысла не имеет: у node_load1 нет `mode`, у
# http_requests_latency нет `fstype`. Поэтому лейблы и их значения смотри
# `describe.sh <метрика>`, а не глобальным списком.
#
# Использование:
#   catalog.sh                          # все метрики: name|type
#   catalog.sh --contains cpu           # фильтр по подстроке имени
#   catalog.sh --prefix node_           # фильтр по префиксу
#   catalog.sh --suffix _seconds_total  # фильтр по суффиксу
#   catalog.sh --contains latency --json
#
# Флаги:
#   --contains STR    метрики, содержащие STR (case-sensitive)
#   --prefix STR      метрики, начинающиеся с STR
#   --suffix STR      метрики, оканчивающиеся на STR
#   --limit N         ограничить число метрик (0 = все; по умолчанию 0)
#   --ds NAME|UID     Prometheus-датасорс (по умолчанию — первый Prometheus)
#   --json            машинный вывод: [{name,type,help}]
#   -h, --help        эта справка
set -euo pipefail

PROG="$(basename "$0")"
DS_UID="${PROM_DATASOURCE_UID:-}"
CONTAINS=""
PREFIX=""
SUFFIX=""
LIMIT=0
JSON=0

die() { local c="${1:-2}"; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$c"; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --contains) CONTAINS="${2:-}"; shift 2 ;;
    --prefix)   PREFIX="${2:-}"; shift 2 ;;
    --suffix)   SUFFIX="${2:-}"; shift 2 ;;
    --limit)    LIMIT="${2:-0}"; shift 2 ;;
    --ds|--uid) DS_UID="${2:-}"; shift 2 ;;
    --json)     JSON=1; shift ;;
    -h|--help)  usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"

# gcx пишет подсказки и ошибки в stderr. При успехе подсказки не нужны, а при
# ошибке её надо показать. Поэтому stderr ловим и печатаем только при сбое.
gcx_err="$(mktemp "${TMPDIR:-/tmp}/catalog.XXXXXX")"
trap 'rm -f "$gcx_err"' EXIT
run_gcx() {
  local status=0
  RUN_OUT="$("$@" 2>"$gcx_err")" || status=$?
  if [[ "$status" -ne 0 ]]; then cat "$gcx_err" >&2; fi
  return "$status"
}

if [[ -z "$DS_UID" ]]; then
  run_gcx gcx datasources list -o json || die 5 "gcx datasources list завершился с ошибкой"
  DS_UID="$(printf '%s' "$RUN_OUT" \
    | jq -s 'map(select(has("datasources")))|last|.datasources // []' \
    | jq -r '[.[] | select(.type=="prometheus")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Prometheus-датасорс не найден (--ds или PROM_DATASOURCE_UID)"

# Имена: metadata даёт тип/help, но НЕ отдаёт серии-суффиксы гистограмм/сводок
# (_bucket/_count/_sum). list-names их знает. Берём объединение: тип — из
# metadata; для суффиксов без метаданных наследуем тип базовой метрики.
run_gcx gcx metrics metadata -d "$DS_UID" -o json || die 5 "gcx metrics metadata завершилась с ошибкой"
md="$(printf '%s' "$RUN_OUT" | jq -s 'map(select(has("data")))|last // {}')"
[[ "$(printf '%s' "$md" | jq -r '.status // empty')" == "success" ]] || die 5 "metadata не удалась"

if run_gcx gcx metrics list-names -d "$DS_UID" --limit 0 -o json; then
  names="$(printf '%s' "$RUN_OUT" | jq -s 'map(select(has("data")))|last|.data // []')"
else
  printf '%s: предупреждение: gcx metrics list-names завершился с ошибкой — беру имена из metadata\n' "$PROG" >&2
  names='[]'
fi
[[ "$(printf '%s' "$names" | jq 'length')" != "0" ]] || names="$(printf '%s' "$md" | jq -c '.data|keys')"

rows="$(jq -cn --argjson md "$(printf '%s' "$md" | jq -c '.data')" \
    --argjson names "$names" \
    --arg c "$CONTAINS" --arg p "$PREFIX" --arg s "$SUFFIX" --argjson lim "$LIMIT" '
  def typeof($n):
    ($md[$n][0].type)
    // (if $n|test("_bucket$") then (($md[($n|sub("_bucket$";""))][0].type) // "histogram_bucket")
        elif $n|test("_sum$")   then (($md[($n|sub("_sum$";""))][0].type) // "summary_sum")
        elif $n|test("_count$") then (($md[($n|sub("_count$";""))][0].type) // "summary_count")
        else "unknown" end);
  $names
  | map({name:., type:typeof(.), help:($md[.][0].help // "")})
  | map(select(
      ($c=="" or (.name|contains($c)))
      and ($p=="" or (.name|startswith($p)))
      and ($s=="" or (.name|endswith($s)))
    ))
  | sort_by(.name)
  | (if $lim>0 then .[0:$lim] else . end)')"

if [[ "$JSON" == "1" ]]; then printf '%s' "$rows" | jq '.'; exit 0; fi
n="$(printf '%s' "$rows" | jq 'length')"
if [[ -z "$CONTAINS" && -z "$PREFIX" && -z "$SUFFIX" && "$LIMIT" == "0" && "$n" -gt 200 ]]; then
  echo "# ВНИМАНИЕ: $n метрик — большой вывод. Сузь: --contains/--prefix/--suffix/--limit." >&2
fi
echo "# метрики (name|type)  datasource: $DS_UID"
echo "# fields: name|type"
printf '%s' "$rows" | jq -r '.[] | "\(.name)|\(.type)"'
