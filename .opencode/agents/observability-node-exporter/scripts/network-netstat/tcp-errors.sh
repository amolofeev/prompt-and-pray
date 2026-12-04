#!/usr/bin/env bash
# tcp-errors.sh — Network Netstat / TCP Errors.
#
# Повторяет панель «TCP Errors» дашборда Node Exporter Full (rYdddlPWk).
# TCP-ошибки: переполнения listen, дропы, ретрансмиты, RST, таймауты.
#
# Единица: pps. Серии: Listen Overflows, Listen Drops, SYN Retransmits, Segment Retransmits, Receive Errors, RST Sent, Receive Queue Drops, Out-of-order Queued, TCP Timeouts.
#
#   tcp-errors.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-errors.sh --selector '…' --since 6h --step 5m
#   tcp-errors.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-errors.sh
METRIC="network-netstat__tcp-errors"
UNIT="pps"
TITLE="Network Netstat / TCP Errors"

read -r -d '' USAGE <<'EOF' || true
tcp-errors.sh — Network Netstat / TCP Errors.

TCP-ошибки: переполнения listen, дропы, ретрансмиты, RST, таймауты.

Единица: pps. Серии: Listen Overflows, Listen Drops, SYN Retransmits, Segment Retransmits, Receive Errors, RST Sent, Receive Queue Drops, Out-of-order Queued, TCP Timeouts.

Использование:
  tcp-errors.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-errors.sh --selector '…' --since 6h --step 5m
  tcp-errors.sh --selector '…' --json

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
  'plain|Listen Overflows|rate(node_netstat_TcpExt_ListenOverflows__SEL__[__RATE__])'
  'plain|Listen Drops|rate(node_netstat_TcpExt_ListenDrops__SEL__[__RATE__])'
  'plain|SYN Retransmits|rate(node_netstat_TcpExt_TCPSynRetrans__SEL__[__RATE__])'
  'plain|Segment Retransmits|rate(node_netstat_Tcp_RetransSegs__SEL__[__RATE__])'
  'plain|Receive Errors|rate(node_netstat_Tcp_InErrs__SEL__[__RATE__])'
  'plain|RST Sent|rate(node_netstat_Tcp_OutRsts__SEL__[__RATE__])'
  'plain|Receive Queue Drops|rate(node_netstat_TcpExt_TCPRcvQDrop__SEL__[__RATE__])'
  'plain|Out-of-order Queued|rate(node_netstat_TcpExt_TCPOFOQueue__SEL__[__RATE__])'
  'plain|TCP Timeouts|rate(node_netstat_TcpExt_TCPTimeouts__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
