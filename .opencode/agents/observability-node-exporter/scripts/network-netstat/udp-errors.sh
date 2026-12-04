#!/usr/bin/env bash
# udp-errors.sh — Network Netstat / UDP Errors.
#
# Повторяет панель «UDP Errors» дашборда Node Exporter Full (rYdddlPWk).
# UDP-ошибки: нет слушателя, переполнение буферов rx/tx.
#
# Единица: pps. Серии: UDP Rx in Errors, UDP No Listener, UDPLite Rx in Errors, UDP Rx in Buffer Errors, UDP Tx out Buffer Errors.
#
#   udp-errors.sh --selector '{job="node",instance="node-exporter:9100"}'
#   udp-errors.sh --selector '…' --since 6h --step 5m
#   udp-errors.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=udp-errors.sh
METRIC="network-netstat__udp-errors"
UNIT="pps"
TITLE="Network Netstat / UDP Errors"

read -r -d '' USAGE <<'EOF' || true
udp-errors.sh — Network Netstat / UDP Errors.

UDP-ошибки: нет слушателя, переполнение буферов rx/tx.

Единица: pps. Серии: UDP Rx in Errors, UDP No Listener, UDPLite Rx in Errors, UDP Rx in Buffer Errors, UDP Tx out Buffer Errors.

Использование:
  udp-errors.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  udp-errors.sh --selector '…' --since 6h --step 5m
  udp-errors.sh --selector '…' --json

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
  'plain|UDP Rx in Errors|rate(node_netstat_Udp_InErrors__SEL__[__RATE__])'
  'plain|UDP No Listener|rate(node_netstat_Udp_NoPorts__SEL__[__RATE__])'
  'plain|UDPLite Rx in Errors|rate(node_netstat_UdpLite_InErrors__SEL__[__RATE__])'
  'plain|UDP Rx in Buffer Errors|rate(node_netstat_Udp_RcvbufErrors__SEL__[__RATE__])'
  'plain|UDP Tx out Buffer Errors|rate(node_netstat_Udp_SndbufErrors__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
