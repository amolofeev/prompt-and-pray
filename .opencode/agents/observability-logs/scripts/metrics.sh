#!/usr/bin/env bash
# [AI] metrics.sh — объёмные метрики логов: кто и сколько писал, динамика,
# всплески. Не показывает тела сообщений — это logs.sh.
#
# Зачем: агент получает готовые числа (счёт, разбивку по шагам), а не собирает
# LogQL и jq руками. Все фильтры (сервис, уровень, grep) применяются внутри.
#
# Использование:
#   metrics.sh                              # счёт по сервисам за 24h
#   metrics.sh --mode count --grep error    # одно число: сколько строк с error
#   metrics.sh --mode timeline --since 6h --step 15m
#   metrics.sh --mode volume --since 1h     # суммарный объём по шагам
#   metrics.sh --by container --since 1h    # группировать по другой метке
#   metrics.sh --service loki --level error # фильтры, как в logs.sh
#   metrics.sh --grep nvme0n1 --since 2h    # только строки с подстрокой
#
# Опции:
#       --mode MODE     counts|count|timeline|volume. По умолчанию counts.
#                       counts — по метке; count — одно число (всего строк).
#       --by LABEL      Метка группировки. По умолчанию service_name.
#   -s, --service NAME  Сервис (можно повторять). Без него — все.
#   -l, --level LEVEL   Уровень: trace|debug|info|warn|error|fatal|critical.
#       --op OP         Сравнение уровня: eq|ge|ne (по умолчанию eq).
#   -i                  Игнорировать регистр в --grep/--grep-not.
#       --grep RE       Оставить строки, содержащие RE (можно повторять).
#       --grep-not RE   Исключить строки, содержащие RE.
#       --step DUR      Шаг для timeline/volume. По умолчанию 1h.
#       --since DUR     Окно «назад» от now. По умолчанию 24h.
#       --from TIME     Начало интервала. Альтернатива --since.
#       --to TIME       Конец интервала.
#       --ds NAME|UID   Loki-датасорс (по умолчанию — первый Loki).
#       --json          Машинный вывод (JSON-ответ Loki как есть).
#
# Коды выхода:
#   0 — успех
#   2 — неверные аргументы
#   3 — нет gcx или jq
#   4 — не найден Loki-датасорс
#   5 — ошибка запроса к Loki
set -euo pipefail

PROG="$(basename "$0")"
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=_lib.sh
source "$HERE/_lib.sh"

DS_UID="${LOKI_DATASOURCE_UID:-}"
MODE="counts"
BY_LABEL="service_name"
LEVEL=""
OP="eq"
SINCE=""
FROM=""
TO=""
STEP="1h"
OUTPUT="text"
DEFAULT_SINCE="24h"

usage() { print_usage "$0"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)      MODE="${2:-}"; shift 2 ;;
    --by)        BY_LABEL="${2:-}"; shift 2 ;;
    -s|--service) SERVICES+=("${2:-}"); shift 2 ;;
    -l|--level)  LEVEL="${2:-}"; shift 2 ;;
    --op)        OP="${2:-}"; shift 2 ;;
    -i)          IGNORE_CASE=1; shift ;;
    --grep)      GREP+=("${2:-}"); shift 2 ;;
    --grep-not)  GREP_NOT+=("${2:-}"); shift 2 ;;
    --step)      STEP="${2:-}"; shift 2 ;;
    --since)     SINCE="${2:-}"; shift 2 ;;
    --from)      FROM="${2:-}"; shift 2 ;;
    --to)        TO="${2:-}"; shift 2 ;;
    --ds|--uid)  DS_UID="${2:-}"; shift 2 ;;
    --json)      OUTPUT="json"; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

need_bins
check_level
check_op
resolve_ds
normalize_time

case "$MODE" in counts|count|timeline|volume) ;; *) die 2 "неизвестный --mode: $MODE (counts|count|timeline|volume)";; esac

sel="$(pipeline_selector)"
case "$MODE" in
  count)
    EXPR="sum(count_over_time($sel [$(range_interval)]))"
    json="$(count_json "$EXPR")" || die 5 "запрос count не удался"
    n="$(count_scalar "$json")"
    if [[ "$OUTPUT" == "json" ]]; then
      jq -n --argjson n "$n" '{count: $n}'
    else
      printf '%s\n' "$n"
    fi
    ;;
  counts)
    EXPR="sum by ($BY_LABEL) (count_over_time($sel [$(range_interval)]))"
    # Точный счёт за окно: при --since — instant; при --from/--to — оценка в
    # --to, чтобы [..] покрыл ровно [from,to] (иначе range отдаёт последний бакет).
    json="$(count_json "$EXPR")" || die 5 "запрос counts не удался"
    if [[ "$OUTPUT" == "json" ]]; then
      jq '[.data.result[]?
          | ((if .value then .value[1] else (.values[-1][1] // "0") end)|tonumber) as $v
          | {label: .metric, value: $v}]
          | sort_by(-.value)' <<<"$json"
    else
      echo "## Кто сколько писал (группировка: $BY_LABEL, окно: $(window_label))"
      render_counts "$json"
    fi
    ;;
  timeline)
    EXPR="sum by ($BY_LABEL) (count_over_time($sel [$STEP]))"
    json="$(loki_metrics "$EXPR" --step "$STEP" $(time_flags_args))" || die 5 "запрос timeline не удался"
    if [[ "$OUTPUT" == "json" ]]; then
      jq '.data.result | map({label: .metric, values: .values})' <<<"$json"
    else
      echo "## Динамика (группировка: $BY_LABEL, шаг: $STEP, окно: $(window_label))"
      render_timeline "$json"
    fi
    ;;
  volume)
    EXPR="sum(count_over_time($sel [$STEP]))"
    json="$(loki_metrics "$EXPR" --step "$STEP" $(time_flags_args))" || die 5 "запрос volume не удался"
    if [[ "$OUTPUT" == "json" ]]; then
      jq '.data.result[0].values // []' <<<"$json"
    else
      echo "## Объём логов (шаг: $STEP, окно: $(window_label)); пик помечен *"
      jq -r '.data.result[0].values[]? | "\(.[0]|tonumber|strftime("%m-%d %H:%M"))\t\(.[1]|tonumber)"' <<<"$json" \
        | awk -F'\t' '
          {t[NR]=$1; v[NR]=$2; if ($2>max){max=$2; mi=NR}}
          END {for(i=1;i<=NR;i++) printf "%s  %8d%s\n", t[i], v[i], (i==mi?"  *":"")}'
    fi
    ;;
esac
