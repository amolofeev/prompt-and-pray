#!/usr/bin/env bash
# icmp-in-out.sh — Network Netstat / ICMP In / Out.
#
# Повторяет панель «ICMP In / Out» дашборда Node Exporter Full (rYdddlPWk).
# ICMP-сообщения rx/tx в секунду.
#
# Единица: pps. Серии: ICMP Rx in, ICMP Tx out.
#
#   icmp-in-out.sh --selector '{job="node",instance="node-exporter:9100"}'
#   icmp-in-out.sh --selector '…' --since 6h --step 5m
#   icmp-in-out.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=icmp-in-out.sh
METRIC="network-netstat__icmp-in-out"
UNIT="pps"
TITLE="Network Netstat / ICMP In / Out"

read -r -d '' USAGE <<'EOF' || true
icmp-in-out.sh — Network Netstat / ICMP In / Out.

ICMP-сообщения rx/tx в секунду.

Единица: pps. Серии: ICMP Rx in, ICMP Tx out.

Использование:
  icmp-in-out.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  icmp-in-out.sh --selector '…' --since 6h --step 5m
  icmp-in-out.sh --selector '…' --json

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
  'plain|ICMP Rx in|rate(node_netstat_Icmp_InMsgs__SEL__[__RATE__])'
  'plain|ICMP Tx out|rate(node_netstat_Icmp_OutMsgs__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
