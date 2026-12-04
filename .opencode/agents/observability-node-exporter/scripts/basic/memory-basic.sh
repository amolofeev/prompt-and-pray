#!/usr/bin/env bash
# memory-basic.sh — Basic CPU / Mem / Net / Disk / Memory Basic.
#
# Повторяет панель «Memory Basic» дашборда Node Exporter Full (rYdddlPWk).
# Память и swap: total, used, cache+buffer, free, swap used (байты).
#
# Единица: bytes. Серии: Total, Used, Cache + Buffer, Free, Swap used.
#
#   memory-basic.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-basic.sh --selector '…' --since 6h --step 5m
#   memory-basic.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-basic.sh
METRIC="basic__memory-basic"
UNIT="bytes"
TITLE="Basic CPU / Mem / Net / Disk / Memory Basic"

read -r -d '' USAGE <<'EOF' || true
memory-basic.sh — Basic CPU / Mem / Net / Disk / Memory Basic.

Память и swap: total, used, cache+buffer, free, swap used (байты).

Единица: bytes. Серии: Total, Used, Cache + Buffer, Free, Swap used.

Использование:
  memory-basic.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-basic.sh --selector '…' --since 6h --step 5m
  memory-basic.sh --selector '…' --json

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
  'plain|Total|node_memory_MemTotal_bytes__SEL__'
  'plain|Used|node_memory_MemTotal_bytes__SEL__ - node_memory_MemFree_bytes__SEL__ - (node_memory_Cached_bytes__SEL__ + node_memory_Buffers_bytes__SEL__ + node_memory_SReclaimable_bytes__SEL__)'
  'plain|Cache + Buffer|node_memory_Cached_bytes__SEL__ + node_memory_Buffers_bytes__SEL__ + node_memory_SReclaimable_bytes__SEL__'
  'plain|Free|node_memory_MemFree_bytes__SEL__'
  'plain|Swap used|(node_memory_SwapTotal_bytes__SEL__ - node_memory_SwapFree_bytes__SEL__)'
)

collect "${EXPRS[@]}"
render
