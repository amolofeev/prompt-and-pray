#!/usr/bin/env bash
# discover.sh — вводный скрипт: полная таблица параметров для PromQL-фильтров.
#
# Ничего не сужает. Перечисляет все prometheus-датасорсы и все цели скрейпа
# на заданный момент или за заданный интервал — потому что набор целей и
# значений меток (instance, nodename) может отличаться в зависимости от
# времени.
#
# Использование:
#   discover.sh                          # сейчас
#   discover.sh --time 2026-12-04T00:00:00Z
#   discover.sh --since 6h               # за последние 6 часов
#   discover.sh --from 2026-12-03T18:00:00Z --to 2026-12-04T00:00:00Z
#   discover.sh --since 24h --step 5m
#   discover.sh --json
#
# Флаги:
#   --time T        мгновенный срез на момент T (по умолчанию now)
#   --since DUR     диапазон: от (now-DUR) до --to/now
#   --from T        диапазон: начало
#   --to T          диапазон: конец (по умолчанию now)
#   --step DUR      шаг диапазона (по умолчанию — авто в gcx)
#   --json          машинный вывод
#   -h, --help      эта справка
#
# Колонки TARGETS: datasource_name | datasource_uid | job | nodename |
# instance | host | up. В режиме диапазона добавляются first_seen, last_seen,
# points. nodename = "-", если node_uname_info нет.

set -euo pipefail

JSON=0
TIME=""
SINCE=""
FROM=""
TO=""
STEP=""

die() { printf 'discover: %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --time)   TIME="${2:-}";  shift 2 ;;
    --since)  SINCE="${2:-}"; shift 2 ;;
    --from)   FROM="${2:-}";  shift 2 ;;
    --to)     TO="${2:-}";    shift 2 ;;
    --step)   STEP="${2:-}";  shift 2 ;;
    --json)   JSON=1; shift ;;
    -h|--help) sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)        die "неизвестный аргумент: $1" ;;
  esac
done

# --- режим и аргументы времени --------------------------------------------
if [[ -n "$SINCE" && -n "$FROM" ]]; then
  die "--since и --from взаимоисключающие"
fi
if [[ -n "$TIME" && ( -n "$SINCE" || -n "$FROM" || -n "$TO" || -n "$STEP" ) ]]; then
  die "--time задаёт мгновенный срез и несовместим с --since/--from/--to/--step"
fi
if [[ -n "$STEP" && -z "$SINCE" && -z "$FROM" && -z "$TO" ]]; then
  die "--step имеет смысл только с --since/--from/--to"
fi

TIME_ARGS=()
if [[ -n "$SINCE" || -n "$FROM" || -n "$TO" ]]; then
  MODE="range"
  [[ -n "$SINCE" ]] && TIME_ARGS+=(--since "$SINCE")
  [[ -n "$FROM"  ]] && TIME_ARGS+=(--from "$FROM")
  [[ -n "$TO"    ]] && TIME_ARGS+=(--to "$TO")
  [[ -n "$STEP"  ]] && TIME_ARGS+=(--step "$STEP")
else
  MODE="instant"
  [[ -n "$TIME" ]] && TIME_ARGS+=(--time "$TIME")
fi

case "$MODE" in
  instant) CONTEXT="time: ${TIME:-now} (UTC)" ;;
  range)
    r_from="${SINCE:-${FROM:-?}}"; r_to="${TO:-now}"
    CONTEXT="range: ${r_from} .. ${r_to}${STEP:+  (step $STEP)}  (UTC)"
    ;;
esac

command -v gcx >/dev/null || die "нужен gcx"
command -v jq  >/dev/null || die "нужен jq"

# --- датасорсы -------------------------------------------------------------
DS_LIST="$(gcx datasources list -o json 2>/dev/null \
  | jq -s 'map(select(has("datasources")))|last|.datasources // []')"

PROM_DS="$(jq -c '[.[] | select(.type == "prometheus")]' <<<"$DS_LIST")"
[[ "$(jq 'length' <<<"$PROM_DS")" != "0" ]] || die "не найдено ни одного prometheus-датасорса"

# --- цели по каждому датасорсу --------------------------------------------
TARGETS='[]'
WARNINGS='[]'

while IFS= read -r ds; do
  uid="$(jq -r '.uid' <<<"$ds")"
  name="$(jq -r '.name' <<<"$ds")"

  up_json="$(gcx metrics query -d "$uid" 'count by(job,instance) (up)' \
               "${TIME_ARGS[@]}" -o json 2>/dev/null \
             | jq -s 'map(select(has("data")))|last // {}')" || up_json='{}'

  if [[ "$(jq -r '.status // empty' <<<"$up_json")" != "success" ]]; then
    WARNINGS="$(jq -c --arg ds "$name" --arg uid "$uid" \
      '. + [{ds: $ds, uid: $uid, error: "запрос up не удался"}]' <<<"$WARNINGS")"
    continue
  fi

  uname_json="$(gcx metrics query -d "$uid" 'node_uname_info' \
                  "${TIME_ARGS[@]}" -o json 2>/dev/null \
                | jq -s 'map(select(has("data")))|last // {}')" || uname_json='{}'

  chunk="$(jq -nc \
    --arg ds_name "$name" --arg ds_uid "$uid" --arg mode "$MODE" \
    --argjson up "$up_json" --argjson un "$uname_json" '
    ($un.data.result // []) as $u
    | [ ($up.data.result // [])[]
        | .metric.job as $job
        | .metric.instance as $inst
        | (if $mode == "range"
           then {
             val: (.values[-1][1] // "?"),
             f: (.values[0][0]),
             l: (.values[-1][0]),
             n: (.values | length)
           }
           else {val: (.value[1] // "?"), f: null, l: null, n: 1}
           end) as $s
        | ( [ $u[] | select(.metric.job == $job and .metric.instance == $inst)
                   | .metric.nodename // empty ] | unique ) as $nns
        | (if ($nns | length) == 0 then [""] else $nns end) as $names
        | $names[]
        | . as $nn
        | {
            ds_name: $ds_name,
            ds_uid: $ds_uid,
            job: $job,
            nodename: (if $nn == "" then "-" else $nn end),
            instance: $inst,
            host: ($inst | sub(":[0-9]+$"; "")),
            up: $s.val,
            first_seen: (if $s.f == null then null else ($s.f | todateiso8601) end),
            last_seen:  (if $s.l == null then null else ($s.l | todateiso8601) end),
            points: $s.n,
            has_uname: ($nn != ""),
            aliases: ([$job,
                       (if $nn != "" then $nn else empty end),
                       $inst,
                       ($inst | sub(":[0-9]+$"; ""))
                     ] | unique)
          }
      ]')"

  TARGETS="$(jq -nc --argjson a "$TARGETS" --argjson b "$chunk" '$a + $b')"
done < <(jq -c '.[]' <<<"$PROM_DS")

TARGETS="$(jq -c '
  map(. + {
    selector: ("{job=\"" + .job + "\",instance=\"" + .instance + "\"}"),
    key: (.ds_name + ":" + "{job=\"" + .job + "\",instance=\"" + .instance + "\"}")
  })
  | sort_by(.ds_name, .job, .instance)' <<<"$TARGETS")"

# --- JSON ------------------------------------------------------------------
if [[ "$JSON" == "1" ]]; then
  jq -n --arg mode "$MODE" --arg time "$TIME" --arg since "$SINCE" \
        --arg from "$FROM" --arg to "$TO" --arg step "$STEP" \
        --argjson ds "$DS_LIST" --argjson t "$TARGETS" --argjson w "$WARNINGS" \
    '{query: {mode: $mode, time: $time, since: $since, from: $from, to: $to, step: $step},
      datasources: $ds, targets: $t, warnings: $w}'
  exit 0
fi

# --- человеческий вывод ----------------------------------------------------
md_table() {
  awk -F'\t' '
    NR == 1 { printf "|"; for (i=1;i<=NF;i++) printf " %s |", $i; printf "\n|";
              for (i=1;i<=NF;i++) printf "---|"; printf "\n"; next }
    { printf "|"; for (i=1;i<=NF;i++) printf " %s |", $i; printf "\n" }
  '
}

echo "$CONTEXT"
echo

echo "== DATASOURCES =="
echo
{
  printf 'name\tuid\ttype\turl\tdefault\ttargets\n'
  while IFS= read -r ds; do
    name="$(jq -r '.name' <<<"$ds")"
    uid="$(jq -r '.uid' <<<"$ds")"
    type="$(jq -r '.type' <<<"$ds")"
    url="$(jq -r '.url' <<<"$ds")"
    def="$(jq -r 'if .default then "yes" else "no" end' <<<"$ds")"
    if [[ "$type" == "prometheus" ]]; then
      cnt="$(jq --arg n "$name" '[.[] | select(.ds_name == $n)] | length' <<<"$TARGETS")"
    else
      cnt="-"
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$uid" "$type" "$url" "$def" "$cnt"
  done < <(jq -c '.[]' <<<"$DS_LIST")
} | md_table

if [[ "$(jq 'length' <<<"$WARNINGS")" != "0" ]]; then
  echo
  echo "== ПРЕДУПРЕЖДЕНИЯ =="
  jq -r '.[] | "- \(.ds) (\(.uid)): \(.error)"' <<<"$WARNINGS"
fi

echo
echo "== TARGETS  (цели скрейпа за запрошенное время) =="
echo
if [[ "$MODE" == "range" ]]; then
  jq -r '["datasource_name","datasource_uid","job","nodename","instance","host","up","first_seen","last_seen","points"],
         (.[] | [.ds_name,.ds_uid,.job,.nodename,.instance,.host,.up,
                 (.first_seen // "-"),(.last_seen // "-"),(.points|tostring)])
         | @tsv' <<<"$TARGETS" | md_table
else
  jq -r '["datasource_name","datasource_uid","job","nodename","instance","host","up"],
         (.[] | [.ds_name,.ds_uid,.job,.nodename,.instance,.host,.up])
         | @tsv' <<<"$TARGETS" | md_table
fi
