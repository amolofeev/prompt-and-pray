#!/usr/bin/env bash
# netstat-ip-in-out-octets.sh — Network Netstat / Netstat IP In / Out Octets.
#
# Повторяет панель «Netstat IP In / Out Octets» дашборда Node Exporter Full (rYdddlPWk).
# IP-октеты rx/tx в секунду (/proc/net/netstat).
#
# Единица: Bps. Серии: IP Rx in, IP Tx out.
#
#   netstat-ip-in-out-octets.sh --selector '{job="node",instance="node-exporter:9100"}'
#   netstat-ip-in-out-octets.sh --selector '…' --since 6h --step 5m
#   netstat-ip-in-out-octets.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=netstat-ip-in-out-octets.sh
METRIC="network-netstat__netstat-ip-in-out-octets"
UNIT="Bps"
TITLE="Network Netstat / Netstat IP In / Out Octets"

read -r -d '' USAGE <<'EOF' || true
netstat-ip-in-out-octets.sh — Network Netstat / Netstat IP In / Out Octets.

IP-октеты rx/tx в секунду (/proc/net/netstat).

Единица: Bps. Серии: IP Rx in, IP Tx out.

Использование:
  netstat-ip-in-out-octets.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  netstat-ip-in-out-octets.sh --selector '…' --since 6h --step 5m
  netstat-ip-in-out-octets.sh --selector '…' --json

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
  'plain|IP Rx in|rate(node_netstat_IpExt_InOctets__SEL__[__RATE__])'
  'plain|IP Tx out|rate(node_netstat_IpExt_OutOctets__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
