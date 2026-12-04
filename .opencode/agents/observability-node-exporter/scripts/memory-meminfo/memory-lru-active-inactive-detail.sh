#!/usr/bin/env bash
# memory-lru-active-inactive-detail.sh — Memory Meminfo / Memory LRU Active / Inactive Detail.
#
# Повторяет панель «Memory LRU Active / Inactive Detail» дашборда Node Exporter Full (rYdddlPWk).
# Детализация LRU: active/inactive отдельно для file-backed и anon-страниц.
#
# Единица: bytes. Серии: Inactive_file - File-backed memory on inactive LRU list, Inactive_anon – Anonymous memory on inactive LRU (incl. tmpfs & swap cache), Active_file - File-backed memory on active LRU list, Active_anon – Anonymous memory on active LRU (incl. tmpfs & swap cache).
#
#   memory-lru-active-inactive-detail.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-lru-active-inactive-detail.sh --selector '…' --since 6h --step 5m
#   memory-lru-active-inactive-detail.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-lru-active-inactive-detail.sh
METRIC="memory-meminfo__memory-lru-active-inactive-detail"
UNIT="bytes"
TITLE="Memory Meminfo / Memory LRU Active / Inactive Detail"

read -r -d '' USAGE <<'EOF' || true
memory-lru-active-inactive-detail.sh — Memory Meminfo / Memory LRU Active / Inactive Detail.

Детализация LRU: active/inactive отдельно для file-backed и anon-страниц.

Единица: bytes. Серии: Inactive_file - File-backed memory on inactive LRU list, Inactive_anon – Anonymous memory on inactive LRU (incl. tmpfs & swap cache), Active_file - File-backed memory on active LRU list, Active_anon – Anonymous memory on active LRU (incl. tmpfs & swap cache).

Использование:
  memory-lru-active-inactive-detail.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-lru-active-inactive-detail.sh --selector '…' --since 6h --step 5m
  memory-lru-active-inactive-detail.sh --selector '…' --json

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
  'plain|Inactive_file - File-backed memory on inactive LRU list|node_memory_Inactive_file_bytes__SEL__'
  'plain|Inactive_anon – Anonymous memory on inactive LRU (incl. tmpfs & swap cache)|node_memory_Inactive_anon_bytes__SEL__'
  'plain|Active_file - File-backed memory on active LRU list|node_memory_Active_file_bytes__SEL__'
  'plain|Active_anon – Anonymous memory on active LRU (incl. tmpfs & swap cache)|node_memory_Active_anon_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
