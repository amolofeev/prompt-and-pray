#!/usr/bin/env bash
# memory-unevictable-and-mlocked.sh — Memory Meminfo / Memory Unevictable and MLocked.
#
# Повторяет панель «Memory Unevictable and MLocked» дашборда Node Exporter Full (rYdddlPWk).
# Невыгружаемая память: Unevictable и Mlocked.
#
# Единица: bytes. Серии: Unevictable – Kernel-pinned memory (not swappable), Mlocked – Application-locked memory via mlock().
#
#   memory-unevictable-and-mlocked.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-unevictable-and-mlocked.sh --selector '…' --since 6h --step 5m
#   memory-unevictable-and-mlocked.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-unevictable-and-mlocked.sh
METRIC="memory-meminfo__memory-unevictable-and-mlocked"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Unevictable and MLocked"

read -r -d '' USAGE <<'EOF' || true
memory-unevictable-and-mlocked.sh — Memory Meminfo / Memory Unevictable and MLocked.

Невыгружаемая память: Unevictable и Mlocked.

Единица: bytes. Серии: Unevictable – Kernel-pinned memory (not swappable), Mlocked – Application-locked memory via mlock().

Использование:
  memory-unevictable-and-mlocked.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-unevictable-and-mlocked.sh --selector '…' --since 6h --step 5m
  memory-unevictable-and-mlocked.sh --selector '…' --json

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
  'plain|Unevictable – Kernel-pinned memory (not swappable)|node_memory_Unevictable_bytes__SEL__'
  'plain|Mlocked – Application-locked memory via mlock()|node_memory_Mlocked_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
