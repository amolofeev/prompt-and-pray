#!/usr/bin/env bash
# memory-slab.sh — Memory Meminfo / Memory Slab.
#
# Повторяет панель «Memory Slab» дашборда Node Exporter Full (rYdddlPWk).
# Slab-память ядра: reclaimable и unreclaimable.
#
# Единица: bytes. Серии: SUnreclaim – Non-reclaimable slab memory (kernel objects), SReclaimable – Potentially reclaimable slab memory (e.g., inode cache).
#
#   memory-slab.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-slab.sh --selector '…' --since 6h --step 5m
#   memory-slab.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-slab.sh
METRIC="memory-meminfo__memory-slab"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Slab"

read -r -d '' USAGE <<'EOF' || true
memory-slab.sh — Memory Meminfo / Memory Slab.

Slab-память ядра: reclaimable и unreclaimable.

Единица: bytes. Серии: SUnreclaim – Non-reclaimable slab memory (kernel objects), SReclaimable – Potentially reclaimable slab memory (e.g., inode cache).

Использование:
  memory-slab.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-slab.sh --selector '…' --since 6h --step 5m
  memory-slab.sh --selector '…' --json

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
  'plain|SUnreclaim – Non-reclaimable slab memory (kernel objects)|node_memory_SUnreclaim_bytes__SEL__'
  'plain|SReclaimable – Potentially reclaimable slab memory (e.g., inode cache)|node_memory_SReclaimable_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
