#!/usr/bin/env bash
# sockstat-memory-size.sh — Network Sockstat / Sockstat Memory Size.
#
# Повторяет панель «Sockstat Memory Size» дашборда Node Exporter Full (rYdddlPWk).
# Память ядра под TCP/UDP/фрагментацию.
#
# Единица: bytes. Серии: TCP, UDP, Fragmentation.
#
#   sockstat-memory-size.sh --selector '{job="node",instance="node-exporter:9100"}'
#   sockstat-memory-size.sh --selector '…' --since 6h --step 5m
#   sockstat-memory-size.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=sockstat-memory-size.sh
METRIC="network-sockstat__sockstat-memory-size"
UNIT="bytes"
TITLE="Network Sockstat / Sockstat Memory Size"

read -r -d '' USAGE <<'EOF' || true
sockstat-memory-size.sh — Network Sockstat / Sockstat Memory Size.

Память ядра под TCP/UDP/фрагментацию.

Единица: bytes. Серии: TCP, UDP, Fragmentation.

Использование:
  sockstat-memory-size.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  sockstat-memory-size.sh --selector '…' --since 6h --step 5m
  sockstat-memory-size.sh --selector '…' --json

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
  'plain|TCP|node_sockstat_TCP_mem_bytes__SEL__'
  'plain|UDP|node_sockstat_UDP_mem_bytes__SEL__'
  'plain|Fragmentation|node_sockstat_FRAG_memory__SEL__'
)

collect "${EXPRS[@]}"
render
