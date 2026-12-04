#!/usr/bin/env bash
# memory-directmap.sh — Memory Meminfo / Memory DirectMap.
#
# Повторяет панель «Memory DirectMap» дашборда Node Exporter Full (rYdddlPWk).
# DirectMap: сколько памяти отображено страницами 4K/2M/1G.
#
# Единица: bytes. Серии: DirectMap 1G – Memory mapped with 1GB pages, DirectMap 2M – Memory mapped with 2MB pages, DirectMap 4K – Memory mapped with 4KB pages.
#
#   memory-directmap.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-directmap.sh --selector '…' --since 6h --step 5m
#   memory-directmap.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-directmap.sh
METRIC="memory-meminfo__memory-directmap"
UNIT="bytes"
TITLE="Memory Meminfo / Memory DirectMap"

read -r -d '' USAGE <<'EOF' || true
memory-directmap.sh — Memory Meminfo / Memory DirectMap.

DirectMap: сколько памяти отображено страницами 4K/2M/1G.

Единица: bytes. Серии: DirectMap 1G – Memory mapped with 1GB pages, DirectMap 2M – Memory mapped with 2MB pages, DirectMap 4K – Memory mapped with 4KB pages.

Использование:
  memory-directmap.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-directmap.sh --selector '…' --since 6h --step 5m
  memory-directmap.sh --selector '…' --json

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
  'plain|DirectMap 1G – Memory mapped with 1GB pages|node_memory_DirectMap1G_bytes__SEL__'
  'plain|DirectMap 2M – Memory mapped with 2MB pages|node_memory_DirectMap2M_bytes__SEL__'
  'plain|DirectMap 4K – Memory mapped with 4KB pages|node_memory_DirectMap4k_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
