#!/usr/bin/env bash
# tcp-in-out.sh — Network Netstat / TCP In / Out.
#
# Повторяет панель «TCP In / Out» дашборда Node Exporter Full (rYdddlPWk).
# TCP-сегменты rx/tx в секунду.
#
# Единица: pps. Серии: TCP Rx in, TCP Tx out.
#
#   tcp-in-out.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-in-out.sh --selector '…' --since 6h --step 5m
#   tcp-in-out.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-in-out.sh
METRIC="network-netstat__tcp-in-out"
UNIT="pps"
TITLE="Network Netstat / TCP In / Out"

read -r -d '' USAGE <<'EOF' || true
tcp-in-out.sh — Network Netstat / TCP In / Out.

TCP-сегменты rx/tx в секунду.

Единица: pps. Серии: TCP Rx in, TCP Tx out.

Использование:
  tcp-in-out.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-in-out.sh --selector '…' --since 6h --step 5m
  tcp-in-out.sh --selector '…' --json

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
  'plain|TCP Rx in|rate(node_netstat_Tcp_InSegs__SEL__[__RATE__])'
  'plain|TCP Tx out|rate(node_netstat_Tcp_OutSegs__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
