#!/usr/bin/env bash
# memory-page-faults.sh — Memory Vmstat / Memory Page Faults.
#
# Повторяет панель «Memory Page Faults» дашборда Node Exporter Full (rYdddlPWk).
# Page faults: всего, major (с диска) и minor (без диска) в секунду.
#
# Единица: ops. Серии: Pgfault - Page major and minor fault ops, Pgmajfault - Major page fault ops, Pgminfault - Minor page fault ops.
#
#   memory-page-faults.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-page-faults.sh --selector '…' --since 6h --step 5m
#   memory-page-faults.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-page-faults.sh
METRIC="memory-vmstat__memory-page-faults"
UNIT="ops"
TITLE="Memory Vmstat / Memory Page Faults"

read -r -d '' USAGE <<'EOF' || true
memory-page-faults.sh — Memory Vmstat / Memory Page Faults.

Page faults: всего, major (с диска) и minor (без диска) в секунду.

Единица: ops. Серии: Pgfault - Page major and minor fault ops, Pgmajfault - Major page fault ops, Pgminfault - Minor page fault ops.

Использование:
  memory-page-faults.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-page-faults.sh --selector '…' --since 6h --step 5m
  memory-page-faults.sh --selector '…' --json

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
  'plain|Pgfault - Page major and minor fault ops|rate(node_vmstat_pgfault__SEL__[__RATE__])'
  'plain|Pgmajfault - Major page fault ops|rate(node_vmstat_pgmajfault__SEL__[__RATE__])'
  'plain|Pgminfault - Minor page fault ops|rate(node_vmstat_pgfault__SEL__[__RATE__]) - rate(node_vmstat_pgmajfault__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
