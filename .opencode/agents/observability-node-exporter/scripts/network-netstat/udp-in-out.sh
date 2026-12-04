#!/usr/bin/env bash
# udp-in-out.sh — Network Netstat / UDP In / Out.
#
# Повторяет панель «UDP In / Out» дашборда Node Exporter Full (rYdddlPWk).
# UDP-датаграммы rx/tx в секунду.
#
# Единица: pps. Серии: UDP Rx in, UDP Tx out.
#
#   udp-in-out.sh --selector '{job="node",instance="node-exporter:9100"}'
#   udp-in-out.sh --selector '…' --since 6h --step 5m
#   udp-in-out.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=udp-in-out.sh
METRIC="network-netstat__udp-in-out"
UNIT="pps"
TITLE="Network Netstat / UDP In / Out"

read -r -d '' USAGE <<'EOF' || true
udp-in-out.sh — Network Netstat / UDP In / Out.

UDP-датаграммы rx/tx в секунду.

Единица: pps. Серии: UDP Rx in, UDP Tx out.

Использование:
  udp-in-out.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  udp-in-out.sh --selector '…' --since 6h --step 5m
  udp-in-out.sh --selector '…' --json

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
  'plain|UDP Rx in|rate(node_netstat_Udp_InDatagrams__SEL__[__RATE__])'
  'plain|UDP Tx out|rate(node_netstat_Udp_OutDatagrams__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
