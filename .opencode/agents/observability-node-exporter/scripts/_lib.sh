#!/usr/bin/env bash
# _lib.sh — общая часть всех скриптов панелей дашборда. Не запускается напрямую.
#
# Клиент задаёт SCRIPT_NAME, METRIC, UNIT, TITLE, USAGE, вызывает
# parse_args/init_query, собирает EXPRS и вызывает collect/render.
#
# Одинаковые для всех графиков флаги:
#   --ds NAME|UID, --selector SEL,
#   --since DUR | --from T [--to T], --step DUR,
#   --time T, --rate DUR, --mode summary|timeline|both, --json.
#
# Время: всё в UTC — и параметры, и вывод. Шаги печатаются как "MM-DD HH:MMZ",
# локальная зона не применяется.

set -euo pipefail

# --- значения по умолчанию -------------------------------------------------
DS_ARG=""
SEL=""
RATE="1m"
RATE_SET=0
SINCE=""
FROM=""
TO=""
STEP=""
TIME=""
OUT_MODE="both"      # summary | timeline | both
JSON=0

die() { printf '%s: %s\n' "${SCRIPT_NAME:-basic}" "$*" >&2; exit 1; }

# Добавляет метки к селектору: {a="b"} + 'mode="idle"' -> {a="b",mode="idle"}
sel_with() { printf '%s' "${1%\}},${2}}"; }

# --- разбор аргументов -----------------------------------------------------
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --ds)       DS_ARG="${2:-}"; shift 2 ;;
      --selector) SEL="${2:-}"; shift 2 ;;
      --rate)     RATE="${2:-}"; RATE_SET=1; shift 2 ;;
      --since)    SINCE="${2:-}"; shift 2 ;;
      --from)     FROM="${2:-}"; shift 2 ;;
      --to)       TO="${2:-}"; shift 2 ;;
      --step)     STEP="${2:-}"; shift 2 ;;
      --time)     TIME="${2:-}"; shift 2 ;;
      --mode)     OUT_MODE="${2:-}"; shift 2 ;;
      --json)     JSON=1; shift ;;
      -h|--help)  printf '%s\n' "$USAGE"; exit 0 ;;
      *)          die "неизвестный аргумент: $1 (см. --help)" ;;
    esac
  done

  [[ -n "$SEL" ]] || die "укажите --selector, напр. '{job=\"node\",instance=\"node-exporter:9100\"}' (список: .opencode/agents/observability-node-exporter/scripts/discover.sh)"
  [[ "$SEL" == \{*\} ]] || die "селектор должен быть в виде {…}, получено: $SEL"
  case "$OUT_MODE" in summary|timeline|both) ;; *) die "--mode: summary|timeline|both" ;; esac

  if [[ -n "$SINCE" && -n "$FROM" ]]; then die "--since и --from взаимоисключающие"; fi
  if [[ -n "$TIME" && ( -n "$SINCE" || -n "$FROM" || -n "$TO" || -n "$STEP" ) ]]; then
    die "--time несовместим с --since/--from/--to/--step"
  fi
  if [[ -n "$STEP" && -z "$SINCE" && -z "$FROM" && -z "$TO" ]]; then
    die "--step имеет смысл только с --since/--from/--to"
  fi
}

# --- подготовка источника и времени ---------------------------------------
init_query() {
  command -v gcx >/dev/null || die "нужен gcx"
  command -v jq  >/dev/null || die "нужен jq"

  DS_LIST="$(gcx datasources list -o json 2>/dev/null \
    | jq -s 'map(select(has("datasources")))|last|.datasources // []')"

  if [[ -n "$DS_ARG" ]]; then
    DS_UID="$(jq -r --arg x "$DS_ARG" \
      '[.[] | select(.name == $x or .uid == $x)] | first | .uid // empty' <<<"$DS_LIST")"
    [[ -n "$DS_UID" ]] || die "датасорс '$DS_ARG' не найден"
  else
    DS_UID="$(jq -r \
      '[.[] | select(.type == "prometheus")] | (map(select(.default)) + .)[0].uid // empty' \
      <<<"$DS_LIST")"
    [[ -n "$DS_UID" ]] || die "не найден prometheus-датасорс; укажите --ds"
  fi

  DS_NAME="$(jq -r --arg uid "$DS_UID" '.[] | select(.uid == $uid) | .name' <<<"$DS_LIST")"
  DS_TYPE="$(jq -r --arg uid "$DS_UID" '.[] | select(.uid == $uid) | .type' <<<"$DS_LIST")"
  [[ "$DS_TYPE" == "prometheus" ]] || die "датасорс '$DS_NAME' типа '$DS_TYPE', нужен prometheus"

  TIME_ARGS=()
  TIME_LABEL=""
  if [[ -n "$SINCE" || -n "$FROM" || -n "$TO" ]]; then
    QMODE="range"
    STEP="${STEP:-1m}"
    [[ -n "$SINCE" ]] && TIME_ARGS+=(--since "$SINCE")
    [[ -n "$FROM"  ]] && TIME_ARGS+=(--from "$FROM")
    [[ -n "$TO"    ]] && TIME_ARGS+=(--to "$TO")
    TIME_ARGS+=(--step "$STEP")
    TIME_LABEL="range ${SINCE:+${SINCE} }${FROM:-}${FROM:+ }.. ${TO:-now}  (step $STEP, UTC)"
  elif [[ -n "$TIME" ]]; then
    QMODE="instant"
    TIME_ARGS+=(--time "$TIME")
    TIME_LABEL="instant $TIME (UTC)"
  else
    QMODE="range"
    SINCE="1h"
    STEP="${STEP:-1m}"
    TIME_ARGS+=(--since "$SINCE" --step "$STEP")
    TIME_LABEL="range ${SINCE} .. now  (step $STEP, UTC)"
  fi

  # Как $__rate_interval: окно rate() следует за шагом, если --rate не задан.
  if [[ "$QMODE" == "range" && "$RATE_SET" == "0" ]]; then
    RATE="$STEP"
  fi

  SERIES='[]'
  WARNINGS='[]'
}

# --- запросы ---------------------------------------------------------------
# Возвращает последний JSON-документ с .data (отбрасывает hint-строку gcx).
q() {
  gcx metrics query -d "$DS_UID" "$1" ${TIME_ARGS[@]+"${TIME_ARGS[@]}"} -o json 2>/dev/null \
    | jq -s 'map(select(has("data")))|last // {}'
}

# Разворачивает плейсхолдеры __RATE__, __SEL__, __SELn__ (без eval-выполнения
# пользовательских данных). Совместимо с bash 3.2 (macOS): не используем
# [[ -v ]] (4.2+) и не полагаемся на ${!v+set}. Индекс i — наш, числовой.
expand_expr() {
  local e="$1" i=1 val
  e="${e//__RATE__/$RATE}"
  e="${e//__SEL__/$SEL}"
  while eval "val=\${SEL$i+set}"; do
    [ -n "$val" ] || break
    eval "val=\${SEL$i}"
    e="${e//__SEL${i}__/$val}"
    i=$((i + 1))
  done
  printf '%s' "$e"
}

# collect "style|legend|expr" ...
# style: plain | template   (template подставляет {{label}} из метрик)
collect() {
  local item style legend expr res chunk n=0
  for item in "$@"; do
    style="${item%%|*}"; item="${item#*|}"
    legend="${item%%|*}"; expr="${item#*|}"

    expr="$(expand_expr "$expr")"
    res="$(q "$expr")" || res='{}'
    if [[ "$(jq -r '.status // empty' <<<"$res")" != "success" ]]; then
      WARNINGS="$(jq -c --arg e "$legend" '. + [{series: $e, error: "запрос не удался"}]' <<<"$WARNINGS")"
      continue
    fi

    chunk="$(jq -c --arg legend "$legend" --arg style "$style" --arg mode "$QMODE" --argjson order "$n" '
      def tmpl($m; $t):
        reduce ($m | keys[]) as $k
          ($t; gsub("\\{\\{\\s*" + $k + "\\s*\\}\\}"; ($m[$k] | tostring)));
      [ .data.result[]?
        | . as $r
        | {
            legend: (
              if $style == "template" then tmpl($r.metric; $legend)
              else $legend
              end),
            order: $order,
            labels: $r.metric,
            values: (if $mode == "range" then $r.values else [$r.value] end)
          }
      ]' <<<"$res")"

    SERIES="$(jq -nc --argjson a "$SERIES" --argjson b "$chunk" '$a + $b')"
    n=$((n + 1))
  done
}

# --- статистика ------------------------------------------------------------
stats_json() {
  jq -c --arg unit "$UNIT" '
    [ .[]
      | . as $s
      | ([ .values[] | {t: .[0], v: (.[1] | tonumber?)} | select(.v != null and (.v == .v)) ]) as $v
      | {
          legend: $s.legend,
          order: ($s.order // 0),
          instance: ($s.labels.instance // "-"),
          unit: $unit,
          points: ($v | length),
          avg:  (if ($v|length) > 0 then (($v | map(.v) | add) / ($v | length)) else null end),
          min:  (if ($v|length) > 0 then ($v | map(.v) | min) else null end),
          max:  (if ($v|length) > 0 then ($v | map(.v) | max) else null end),
          last: (if ($v|length) > 0 then $v[-1].v else null end),
          first_t: (if ($v|length) > 0 then $v[0].t else null end),
          last_t:  (if ($v|length) > 0 then $v[-1].t else null end),
          values: $v
        }
    ]
    | sort_by(.order, .legend, .instance)' <<<"$SERIES"
}

# --- вывод -----------------------------------------------------------------
# Форматирование чисел в jq (единицы как в дашборде).
FMT_JQ='
def numstr($v):
  if $v == null then "-"
  else
    ((($v*100)|round)/100) as $r
    | if $r == ($r|floor) then ($r|floor|tostring) else ($r|tostring) end
  end;
def human($v; $base; $units):
  (if $v < 0 then -$v else $v end) as $a
  | [$a, 0]
  | until(.[0] < $base or .[1] >= (($units|length)-1); [.[0]/$base, .[1]+1])
  | . as [$n,$i]
  | ((if $v < 0 then "-" else "" end) + numstr($n) + " " + $units[$i]);
def fnum($v; $unit):
  if $v == null then "-"
  elif $unit == "percentunit" then numstr($v*100) + " %"
  elif $unit == "percent"     then numstr($v) + " %"
  elif $unit == "bytes"       then human($v; 1024; ["B","KiB","MiB","GiB","TiB","PiB"])
  elif $unit == "Bps"         then human($v; 1024; ["B/s","KiB/s","MiB/s","GiB/s","TiB/s"])
  elif $unit == "bps"         then human($v; 1000; ["bit/s","kbit/s","Mbit/s","Gbit/s","Tbit/s"])
  elif $unit == "hertz"       then human($v; 1000; ["Hz","kHz","MHz","GHz","THz"])
  elif $unit == "pps"         then numstr($v) + " pps"
  elif $unit == "eps"         then numstr($v) + " eps"
  elif $unit == "iops"        then numstr($v) + " iops"
  elif $unit == "ops"         then numstr($v)
  elif $unit == "s"           then numstr($v) + " s"
  elif $unit == "celsius"     then numstr($v) + " °C"
  elif $unit == "rotrpm"      then numstr($v) + " rpm"
  elif $unit == "decbits"     then numstr($v) + " bit"
  elif $unit == "bool_yes_no" then (if $v >= 1 then "yes" else "no" end)
  elif $unit == "bool"        then (if $v >= 1 then "true" else "false" end)
  elif $unit == "none"        then numstr($v)
  else numstr($v) end;
def ftime($t): if $t == null then "-" else ($t | gmtime | strftime("%m-%d %H:%MZ")) end;
'

md_table() {
  awk -F'\t' '
    NR == 1 { printf "|"; for (i=1;i<=NF;i++) printf " %s |", $i; printf "\n|";
              for (i=1;i<=NF;i++) printf "---|"; printf "\n"; next }
    { printf "|"; for (i=1;i<=NF;i++) printf " %s |", $i; printf "\n" }
  '
}

render() {
  local STATS
  STATS="$(stats_json)"

  if [[ "$JSON" == "1" ]]; then
    jq -n \
      --arg title "$TITLE" --arg metric "$METRIC" --arg unit "$UNIT" \
      --arg ds "$DS_NAME" --arg uid "$DS_UID" --arg selector "$SEL" \
      --arg rate "$RATE" --arg mode "$QMODE" --arg time "$TIME" \
      --arg since "$SINCE" --arg from "$FROM" --arg to "$TO" --arg step "$STEP" \
      --argjson series "$STATS" --argjson warnings "$WARNINGS" '
      {tool: $title, metric: $metric, unit: $unit,
       datasource: {name: $ds, uid: $uid}, selector: $selector, rate: $rate,
       query: {mode: $mode, time: $time, since: $since, from: $from, to: $to, step: $step},
       series: $series, warnings: $warnings}'
    exit 0
  fi

  echo "$TITLE"
  echo "datasource: $DS_NAME ($DS_UID)"
  echo "selector:   $SEL"
  echo "query:      $TIME_LABEL"
  echo "rate:       $RATE  (аналог \$__rate_interval)"
  echo

  if [[ "$(jq 'length' <<<"$WARNINGS")" != "0" ]]; then
    echo "== ПРЕДУПРЕЖДЕНИЯ =="
    jq -r '.[] | "- \(.series): \(.error)"' <<<"$WARNINGS"
    echo
  fi

  if [[ "$OUT_MODE" == "summary" || "$OUT_MODE" == "both" ]]; then
    echo "== СВОДКА =="
    echo
    jq -r --arg unit "$UNIT" "${FMT_JQ}"'
      ["Серия","instance","avg","min","max","last","точек"],
      (.[] | [.legend, .instance, fnum(.avg;$unit), fnum(.min;$unit),
              fnum(.max;$unit), fnum(.last;$unit), (.points|tostring)])
      | @tsv' <<<"$STATS" | md_table
    echo
  fi

  if [[ "$OUT_MODE" == "timeline" || "$OUT_MODE" == "both" ]]; then
    echo "== ПО ШАГАМ =="
    echo
    jq -r --arg unit "$UNIT" "${FMT_JQ}"'
      ["Время (UTC)","Серия","instance","Значение"],
      ([ .[] | . as $s | .values[]
         | {t: .t, legend: $s.legend, instance: $s.instance, v: .v} ]
       | sort_by(.t, .legend, .instance)
       | .[] | [ftime(.t), .legend, .instance, fnum(.v;$unit)])
      | @tsv' <<<"$STATS" | md_table
  fi
}
