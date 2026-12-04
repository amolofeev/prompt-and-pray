#!/usr/bin/env bash
# memory-vmalloc.sh — Memory Meminfo / Memory Vmalloc.
#
# Повторяет панель «Memory Vmalloc» дашборда Node Exporter Full (rYdddlPWk).
# Vmalloc: всего/использовано/крупнейший свободный блок.
#
# Единица: bytes. Серии: Vmalloc Free Chunk – Largest available block in vmalloc area, Vmalloc Total – Total size of the vmalloc memory area, Vmalloc Used – Portion of vmalloc area currently in use.
#
#   memory-vmalloc.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-vmalloc.sh --selector '…' --since 6h --step 5m
#   memory-vmalloc.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-vmalloc.sh
METRIC="memory-meminfo__memory-vmalloc"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Vmalloc"

read -r -d '' USAGE <<'EOF' || true
memory-vmalloc.sh — Memory Meminfo / Memory Vmalloc.

Vmalloc: всего/использовано/крупнейший свободный блок.

Единица: bytes. Серии: Vmalloc Free Chunk – Largest available block in vmalloc area, Vmalloc Total – Total size of the vmalloc memory area, Vmalloc Used – Portion of vmalloc area currently in use.

Использование:
  memory-vmalloc.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-vmalloc.sh --selector '…' --since 6h --step 5m
  memory-vmalloc.sh --selector '…' --json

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
  'plain|Vmalloc Free Chunk – Largest available block in vmalloc area|node_memory_VmallocChunk_bytes__SEL__'
  'plain|Vmalloc Total – Total size of the vmalloc memory area|node_memory_VmallocTotal_bytes__SEL__'
  'plain|Vmalloc Used – Portion of vmalloc area currently in use|node_memory_VmallocUsed_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
