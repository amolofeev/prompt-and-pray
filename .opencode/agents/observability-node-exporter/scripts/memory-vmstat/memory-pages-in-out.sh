#!/usr/bin/env bash
# memory-pages-in-out.sh — Memory Vmstat / Memory Pages In / Out.
#
# Повторяет панель «Memory Pages In / Out» дашборда Node Exporter Full (rYdddlPWk).
# Page in/out: скорость чтения/записи страниц с диска (/proc/vmstat).
#
# Единица: ops. Серии: Pagesin - Page in ops, Pagesout - Page out ops.
#
#   memory-pages-in-out.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-pages-in-out.sh --selector '…' --since 6h --step 5m
#   memory-pages-in-out.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-pages-in-out.sh
METRIC="memory-vmstat__memory-pages-in-out"
UNIT="ops"
TITLE="Memory Vmstat / Memory Pages In / Out"

read -r -d '' USAGE <<'EOF' || true
memory-pages-in-out.sh — Memory Vmstat / Memory Pages In / Out.

Page in/out: скорость чтения/записи страниц с диска (/proc/vmstat).

Единица: ops. Серии: Pagesin - Page in ops, Pagesout - Page out ops.

Использование:
  memory-pages-in-out.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-pages-in-out.sh --selector '…' --since 6h --step 5m
  memory-pages-in-out.sh --selector '…' --json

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
  'plain|Pagesin - Page in ops|rate(node_vmstat_pgpgin__SEL__[__RATE__])'
  'plain|Pagesout - Page out ops|rate(node_vmstat_pgpgout__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
