#!/usr/bin/env bash
# memory-committed.sh — Memory Meminfo / Memory Committed.
#
# Повторяет панель «Memory Committed» дашборда Node Exporter Full (rYdddlPWk).
# Committed_AS против CommitLimit: сколько памяти обещано процессам и предел.
#
# Единица: bytes. Серии: Committed_AS – Memory promised to processes (not necessarily used), CommitLimit - Max allowable committed memory.
#
#   memory-committed.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-committed.sh --selector '…' --since 6h --step 5m
#   memory-committed.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-committed.sh
METRIC="memory-meminfo__memory-committed"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Committed"

read -r -d '' USAGE <<'EOF' || true
memory-committed.sh — Memory Meminfo / Memory Committed.

Committed_AS против CommitLimit: сколько памяти обещано процессам и предел.

Единица: bytes. Серии: Committed_AS – Memory promised to processes (not necessarily used), CommitLimit - Max allowable committed memory.

Использование:
  memory-committed.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-committed.sh --selector '…' --since 6h --step 5m
  memory-committed.sh --selector '…' --json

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
  'plain|Committed_AS – Memory promised to processes (not necessarily used)|node_memory_Committed_AS_bytes__SEL__'
  'plain|CommitLimit - Max allowable committed memory|node_memory_CommitLimit_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
