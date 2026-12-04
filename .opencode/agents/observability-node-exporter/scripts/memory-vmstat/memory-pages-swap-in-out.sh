#!/usr/bin/env bash
# memory-pages-swap-in-out.sh — Memory Vmstat / Memory Pages Swap In / Out.
#
# Повторяет панель «Memory Pages Swap In / Out» дашборда Node Exporter Full (rYdddlPWk).
# Swap in/out: скорость подкачки страниц.
#
# Единица: ops. Серии: Pswpin - Pages swapped in, Pswpout - Pages swapped out.
#
#   memory-pages-swap-in-out.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-pages-swap-in-out.sh --selector '…' --since 6h --step 5m
#   memory-pages-swap-in-out.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-pages-swap-in-out.sh
METRIC="memory-vmstat__memory-pages-swap-in-out"
UNIT="ops"
TITLE="Memory Vmstat / Memory Pages Swap In / Out"

read -r -d '' USAGE <<'EOF' || true
memory-pages-swap-in-out.sh — Memory Vmstat / Memory Pages Swap In / Out.

Swap in/out: скорость подкачки страниц.

Единица: ops. Серии: Pswpin - Pages swapped in, Pswpout - Pages swapped out.

Использование:
  memory-pages-swap-in-out.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-pages-swap-in-out.sh --selector '…' --since 6h --step 5m
  memory-pages-swap-in-out.sh --selector '…' --json

Общие флаги:
  --selector SEL  обязателен, напр. '{job="node",instance="node-exporter:9100"}'
  --ds NAME|UID   prometheus-датасорс (по умолчанию — дефолтный)
  --since DUR     диапазон от now-DUR (по умолчанию 1h; UTC)
  --from T / --to T   произвольный диапазон (все времена — UTC)
  --step DUR      шаг диапазона (по умолчанию 1m)
  --time T        мгновенный срез вместо диапазона (все времена — UTC)
  --rate DUR      окно rate() (по умолчанию = --step)
  --mode M        summary | timeline | both (по умолчанию both)
  --json          машинный вывод
  -h, --help      эта справка

Список целей и селекторов: .opencode/agents/observability-node-exporter/scripts/discover.sh
EOF

source "$(dirname "$0")/../_lib.sh"

parse_args "$@"
init_query

EXPRS=(
  'plain|Pswpin - Pages swapped in|rate(node_vmstat_pswpin__SEL__[__RATE__])'
  'plain|Pswpout - Pages swapped out|rate(node_vmstat_pswpout__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
