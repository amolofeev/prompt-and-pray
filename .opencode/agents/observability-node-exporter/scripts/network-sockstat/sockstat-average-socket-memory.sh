#!/usr/bin/env bash
# sockstat-average-socket-memory.sh — Network Sockstat / Sockstat Average Socket Memory.
#
# Повторяет панель «Sockstat Average Socket Memory» дашборда Node Exporter Full (rYdddlPWk).
# Средняя память на один TCP/UDP сокет (для тюнинга буферов).
#
# Единица: bytes. Серии: TCP, UDP.
#
#   sockstat-average-socket-memory.sh --selector '{job="node",instance="node-exporter:9100"}'
#   sockstat-average-socket-memory.sh --selector '…' --since 6h --step 5m
#   sockstat-average-socket-memory.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=sockstat-average-socket-memory.sh
METRIC="network-sockstat__sockstat-average-socket-memory"
UNIT="bytes"
TITLE="Network Sockstat / Sockstat Average Socket Memory"

read -r -d '' USAGE <<'EOF' || true
sockstat-average-socket-memory.sh — Network Sockstat / Sockstat Average Socket Memory.

Средняя память на один TCP/UDP сокет (для тюнинга буферов).

Единица: bytes. Серии: TCP, UDP.

Использование:
  sockstat-average-socket-memory.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  sockstat-average-socket-memory.sh --selector '…' --since 6h --step 5m
  sockstat-average-socket-memory.sh --selector '…' --json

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
  'plain|TCP|(node_sockstat_TCP_inuse__SEL__ > bool 0) * (node_sockstat_TCP_mem_bytes__SEL__ / node_sockstat_TCP_inuse__SEL__)'
  'plain|UDP|(node_sockstat_UDP_inuse__SEL__ > bool 0) * (node_sockstat_UDP_mem_bytes__SEL__ / node_sockstat_UDP_inuse__SEL__)'
)

collect "${EXPRS[@]}"
render
