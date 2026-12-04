#!/usr/bin/env bash
# memory-hugepages.sh — Memory Meminfo / Memory HugePages.
#
# Повторяет панель «Memory HugePages» дашборда Node Exporter Full (rYdddlPWk).
# HugePages: used/reserved/surplus/total в байтах.
#
# Единица: bytes. Серии: HugePages Used – Currently allocated, HugePages Reserved – Promised but unused, HugePages Surplus – Dynamic pool extension, HugePages Total – Reserved memory.
#
#   memory-hugepages.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-hugepages.sh --selector '…' --since 6h --step 5m
#   memory-hugepages.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-hugepages.sh
METRIC="memory-meminfo__memory-hugepages"
UNIT="bytes"
TITLE="Memory Meminfo / Memory HugePages"

read -r -d '' USAGE <<'EOF' || true
memory-hugepages.sh — Memory Meminfo / Memory HugePages.

HugePages: used/reserved/surplus/total в байтах.

Единица: bytes. Серии: HugePages Used – Currently allocated, HugePages Reserved – Promised but unused, HugePages Surplus – Dynamic pool extension, HugePages Total – Reserved memory.

Использование:
  memory-hugepages.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-hugepages.sh --selector '…' --since 6h --step 5m
  memory-hugepages.sh --selector '…' --json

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
  'plain|HugePages Used – Currently allocated|(node_memory_HugePages_Total__SEL__ - node_memory_HugePages_Free__SEL__) * node_memory_Hugepagesize_bytes__SEL__'
  'plain|HugePages Reserved – Promised but unused|node_memory_HugePages_Rsvd__SEL__ * node_memory_Hugepagesize_bytes__SEL__'
  'plain|HugePages Surplus – Dynamic pool extension|node_memory_HugePages_Surp__SEL__ * node_memory_Hugepagesize_bytes__SEL__'
  'plain|HugePages Total – Reserved memory|node_memory_HugePages_Total__SEL__ * node_memory_Hugepagesize_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
