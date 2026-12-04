#!/usr/bin/env bash
# sockstat-udp.sh — Network Sockstat / Sockstat UDP.
#
# Повторяет панель «Sockstat UDP» дашборда Node Exporter Full (rYdddlPWk).
# UDP и UDPLite сокеты in-use.
#
# Единица: short. Серии: UDPLite - In-Use Sockets, UDP - In-Use Sockets.
#
#   sockstat-udp.sh --selector '{job="node",instance="node-exporter:9100"}'
#   sockstat-udp.sh --selector '…' --since 6h --step 5m
#   sockstat-udp.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=sockstat-udp.sh
METRIC="network-sockstat__sockstat-udp"
UNIT="short"
TITLE="Network Sockstat / Sockstat UDP"

read -r -d '' USAGE <<'EOF' || true
sockstat-udp.sh — Network Sockstat / Sockstat UDP.

UDP и UDPLite сокеты in-use.

Единица: short. Серии: UDPLite - In-Use Sockets, UDP - In-Use Sockets.

Использование:
  sockstat-udp.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  sockstat-udp.sh --selector '…' --since 6h --step 5m
  sockstat-udp.sh --selector '…' --json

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
  'plain|UDPLite - In-Use Sockets|node_sockstat_UDPLITE_inuse__SEL__'
  'plain|UDP - In-Use Sockets|node_sockstat_UDP_inuse__SEL__'
)

collect "${EXPRS[@]}"
render
