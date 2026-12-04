#!/usr/bin/env bash
# tcp-connections.sh — Network Netstat / TCP Connections.
#
# Повторяет панель «TCP Connections» дашборда Node Exporter Full (rYdddlPWk).
# Текущие TCP-соединения и максимальный лимит.
#
# Единица: short. Серии: Current Connections, Max Connections.
#
#   tcp-connections.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-connections.sh --selector '…' --since 6h --step 5m
#   tcp-connections.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-connections.sh
METRIC="network-netstat__tcp-connections"
UNIT="short"
TITLE="Network Netstat / TCP Connections"

read -r -d '' USAGE <<'EOF' || true
tcp-connections.sh — Network Netstat / TCP Connections.

Текущие TCP-соединения и максимальный лимит.

Единица: short. Серии: Current Connections, Max Connections.

Использование:
  tcp-connections.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-connections.sh --selector '…' --since 6h --step 5m
  tcp-connections.sh --selector '…' --json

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
  'plain|Current Connections|node_netstat_Tcp_CurrEstab__SEL__'
  'plain|Max Connections|node_netstat_Tcp_MaxConn__SEL__'
)

collect "${EXPRS[@]}"
render
