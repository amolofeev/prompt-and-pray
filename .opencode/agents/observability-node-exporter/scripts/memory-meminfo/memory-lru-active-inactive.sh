#!/usr/bin/env bash
# memory-lru-active-inactive.sh — Memory Meminfo / Memory LRU Active / Inactive (%).
#
# Повторяет панель «Memory LRU Active / Inactive (%)» дашборда Node Exporter Full (rYdddlPWk).
# Доля active/inactive страниц LRU от всей RAM.
#
# Единица: percentunit. Серии: Inactive – Less recently used memory, more likely to be reclaimed, Active – Recently used memory, retained unless under pressure.
#
#   memory-lru-active-inactive.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-lru-active-inactive.sh --selector '…' --since 6h --step 5m
#   memory-lru-active-inactive.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-lru-active-inactive.sh
METRIC="memory-meminfo__memory-lru-active-inactive"
UNIT="percentunit"
TITLE="Memory Meminfo / Memory LRU Active / Inactive (%)"

read -r -d '' USAGE <<'EOF' || true
memory-lru-active-inactive.sh — Memory Meminfo / Memory LRU Active / Inactive (%).

Доля active/inactive страниц LRU от всей RAM.

Единица: percentunit. Серии: Inactive – Less recently used memory, more likely to be reclaimed, Active – Recently used memory, retained unless under pressure.

Использование:
  memory-lru-active-inactive.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-lru-active-inactive.sh --selector '…' --since 6h --step 5m
  memory-lru-active-inactive.sh --selector '…' --json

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
  'plain|Inactive – Less recently used memory, more likely to be reclaimed|(node_memory_Inactive_bytes__SEL__) / (node_memory_MemTotal_bytes__SEL__)'
  'plain|Active – Recently used memory, retained unless under pressure|(node_memory_Active_bytes__SEL__) / (node_memory_MemTotal_bytes__SEL__)'
)

collect "${EXPRS[@]}"
render
