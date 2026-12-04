#!/usr/bin/env bash
# tcp-stat-persistent.sh — Network Netstat / TCP Stat Persistent.
#
# Повторяет панель «TCP Stat Persistent» дашборда Node Exporter Full (rYdddlPWk).
# TCP-сокеты в устойчивых состояниях: established, fin_wait2, listen, time_wait, close_wait.
#
# Единица: short. Серии: Established, FIN_WAIT2, Listen, TIME_WAIT, CLOSE_WAIT.
#
#   tcp-stat-persistent.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-stat-persistent.sh --selector '…' --since 6h --step 5m
#   tcp-stat-persistent.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-stat-persistent.sh
METRIC="network-netstat__tcp-stat-persistent"
UNIT="short"
TITLE="Network Netstat / TCP Stat Persistent"

read -r -d '' USAGE <<'EOF' || true
tcp-stat-persistent.sh — Network Netstat / TCP Stat Persistent.

TCP-сокеты в устойчивых состояниях: established, fin_wait2, listen, time_wait, close_wait.

Единица: short. Серии: Established, FIN_WAIT2, Listen, TIME_WAIT, CLOSE_WAIT.

Использование:
  tcp-stat-persistent.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-stat-persistent.sh --selector '…' --since 6h --step 5m
  tcp-stat-persistent.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'state="established"')"
SEL2="$(sel_with "$SEL" 'state="fin_wait2"')"
SEL3="$(sel_with "$SEL" 'state="listen"')"
SEL4="$(sel_with "$SEL" 'state="time_wait"')"
SEL5="$(sel_with "$SEL" 'state="close_wait"')"

EXPRS=(
  'plain|Established|node_tcp_connection_states__SEL1__'
  'plain|FIN_WAIT2|node_tcp_connection_states__SEL2__'
  'plain|Listen|node_tcp_connection_states__SEL3__'
  'plain|TIME_WAIT|node_tcp_connection_states__SEL4__'
  'plain|CLOSE_WAIT|node_tcp_connection_states__SEL5__'
)

collect "${EXPRS[@]}"
render
