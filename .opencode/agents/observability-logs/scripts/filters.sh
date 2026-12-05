#!/usr/bin/env bash
# [AI] filters.sh — что доступно для фильтрации в Loki: метки и их значения,
# стримы, поля structured metadata.
#
# Зачем: агент не должен сам придумывать селекторы и метки. Скрипт через
# `gcx logs labels` / `series` отвечает, какие метки существуют, какие у них
# значения и какие стримы есть, — чтобы дальше осознанно строить запросы.
#
# Использование:
#   filters.sh                          # список меток
#   filters.sh --values service_name    # значения метки service_name
#   filters.sh --values service_name --match '{job="docker"}'
#   filters.sh --streams --match '{service_name="loki"}'
#   filters.sh --fields --match '{service_name="loki"}'
#   filters.sh --all                    # метки и все их значения
#
# Опции:
#       --values NAME   Значения указанной метки (вместо списка меток).
#       --all           Метки и значения всех меток.
#       --streams       Список стримов (серия `series`) по селектору.
#       --fields        Поля structured metadata, встречающиеся в выборке.
#       --match SEL     Дополнительный stream selector, напр. '{job="docker"}'.
#       --since DUR     Окно «назад» от now. По умолчанию 24h.
#       --from TIME     Начало интервала. Альтернатива --since.
#       --to TIME       Конец интервала.
#       --ds NAME|UID   Loki-датасорс (по умолчанию — первый Loki).
#       --json          Машинный вывод (JSON-массив).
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
MODE="labels"          # labels | values | all | streams | fields
VALUE_LABEL=""
MATCH=""
SINCE=""
FROM=""
TO=""
OUTPUT="text"
DEFAULT_SINCE="24h"

usage() { print_usage "$0"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --values)  MODE="values"; VALUE_LABEL="${2:-}"; shift 2 ;;
    --all)     MODE="all"; shift ;;
    --streams) MODE="streams"; shift ;;
    --fields)  MODE="fields"; shift ;;
    --match)   MATCH="${2:-}"; shift 2 ;;
    --since)   SINCE="${2:-}"; shift 2 ;;
    --from)    FROM="${2:-}"; shift 2 ;;
    --to)      TO="${2:-}"; shift 2 ;;
    --ds|--uid) DS_UID="${2:-}"; shift 2 ;;
    --json)    OUTPUT="json"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

need_bins
resolve_ds
normalize_time

if [[ -n "$MATCH" && "$MATCH" != \{*\} ]]; then
  die 2 "--match должен быть selector вида {…}, получено: $MATCH"
fi

# Флаги времени для logs query (fields).
time_args=()
if [[ -n "$SINCE" ]]; then time_args+=(--since "$SINCE")
else time_args+=(--from "$FROM"); [[ -n "$TO" ]] && time_args+=(--to "$TO")
fi

# --- собирает значения функции в массив, печатает ---
collect() {         # collect <jq-path>  (читает JSON со stdin)
  local path="$1" v
  local -a vals=()
  while IFS= read -r v; do [[ -n "$v" ]] && vals+=("$v"); done < <(jq -r "$path" 2>/dev/null)
  emit_lines ${vals[@]+"${vals[@]}"}
}

do_labels() {
  local args=(-d "$DS_UID" -o json) json
  [[ -n "$MATCH" ]] && args+=(--query "$MATCH")
  json="$(gcx logs labels "${args[@]}" 2>/dev/null)" || die 5 "запрос labels не удался"
  collect '.data[]?' <<<"$json"
}

do_values() {
  [[ -n "$VALUE_LABEL" ]] || die 2 "--values требует имя метки"
  local args=(-d "$DS_UID" -o json --label "$VALUE_LABEL") json
  [[ -n "$MATCH" ]] && args+=(--query "$MATCH")
  json="$(gcx logs labels "${args[@]}" 2>/dev/null)" || die 5 "запрос значений не удался"
  collect '.data[]?' <<<"$json"
}

do_streams() {
  [[ -n "$MATCH" ]] || die 2 "--streams требует --match '{…}'"
  local json
  json="$(gcx logs series -d "$DS_UID" --match "$MATCH" -o json 2>/dev/null)" \
    || die 5 "запрос series не удался"
  if [[ "$OUTPUT" == "json" ]]; then
    jq -c '.data[]?' <<<"$json"
  else
    jq -r '.data[]? | [to_entries[] | "\(.key)=\(.value)"] | join(", ")' <<<"$json"
  fi
}

do_fields() {
  local json
  json="$(loki_query_json "${MATCH:-\{service_name=~\".+\"\}}" \
    ${time_args[@]+"${time_args[@]}"} --limit 200)" \
    || die 5 "запрос выборки не удался"
  local -a fields=() f
  while IFS= read -r f; do [[ -n "$f" ]] && fields+=("$f"); done \
    < <(jq -r '[.data.result[]?.values[]?.structuredMetadata | keys[]?] | unique[]?' <<<"$json")
  emit_lines ${fields[@]+"${fields[@]}"}
}

case "$MODE" in
  labels)  do_labels ;;
  values)  do_values ;;
  streams) do_streams ;;
  fields)  do_fields ;;
  all)
    do_all() {
      local args=(-d "$DS_UID" -o json)
      [[ -n "$MATCH" ]] && args+=(--query "$MATCH")
      local json
      json="$(gcx logs labels "${args[@]}" 2>/dev/null)" || die 5 "запрос labels не удался"
      local -a labels=()
      local l vals
      while IFS= read -r l; do [[ -n "$l" ]] && labels+=("$l"); done \
        < <(jq -r '.data[]?' <<<"$json")
      for l in ${labels[@]+"${labels[@]}"}; do
        vals="$(gcx logs labels "${args[@]}" --label "$l" 2>/dev/null \
          | jq -r '[.data[]?] | join(",")')"
        printf '%s=%s\n' "$l" "$vals"
      done
    }
    if [[ "$OUTPUT" == "json" ]]; then
      do_all | jq -R -s 'split("\n")|map(select(length>0))
        |map(split("=")|{(.[0]): (.[1]|split(","))})|add // {}'
    else
      do_all | sed 's/=/ = /'
    fi
    ;;
esac
