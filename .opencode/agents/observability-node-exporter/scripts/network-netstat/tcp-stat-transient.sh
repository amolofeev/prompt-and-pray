#!/usr/bin/env bash
# tcp-stat-transient.sh — Network Netstat / TCP Stat Transient.
#
# Повторяет панель «TCP Stat Transient» дашборда Node Exporter Full (rYdddlPWk).
# TCP-сокеты в переходных состояниях: syn_sent, syn_recv, fin_wait1, close, last_ack, closing.
#
# Единица: short. Серии: SYN_SENT, SYN_RECV, FIN_WAIT1, CLOSE, LAST_ACK, CLOSING.
#
#   tcp-stat-transient.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-stat-transient.sh --selector '…' --since 6h --step 5m
#   tcp-stat-transient.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-stat-transient.sh
METRIC="network-netstat__tcp-stat-transient"
UNIT="short"
TITLE="Network Netstat / TCP Stat Transient"

read -r -d '' USAGE <<'EOF' || true
tcp-stat-transient.sh — Network Netstat / TCP Stat Transient.

TCP-сокеты в переходных состояниях: syn_sent, syn_recv, fin_wait1, close, last_ack, closing.

Единица: short. Серии: SYN_SENT, SYN_RECV, FIN_WAIT1, CLOSE, LAST_ACK, CLOSING.

Использование:
  tcp-stat-transient.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-stat-transient.sh --selector '…' --since 6h --step 5m
  tcp-stat-transient.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'state="syn_sent"')"
SEL2="$(sel_with "$SEL" 'state="syn_recv"')"
SEL3="$(sel_with "$SEL" 'state="fin_wait1"')"
SEL4="$(sel_with "$SEL" 'state="close"')"
SEL5="$(sel_with "$SEL" 'state="last_ack"')"
SEL6="$(sel_with "$SEL" 'state="closing"')"

EXPRS=(
  'plain|SYN_SENT|node_tcp_connection_states__SEL1__'
  'plain|SYN_RECV|node_tcp_connection_states__SEL2__'
  'plain|FIN_WAIT1|node_tcp_connection_states__SEL3__'
  'plain|CLOSE|node_tcp_connection_states__SEL4__'
  'plain|LAST_ACK|node_tcp_connection_states__SEL5__'
  'plain|CLOSING|node_tcp_connection_states__SEL6__'
)

collect "${EXPRS[@]}"
render
