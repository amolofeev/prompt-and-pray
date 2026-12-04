#!/usr/bin/env bash
# tcp-socket-queue.sh — Network Netstat / TCP Socket Queue.
#
# Повторяет панель «TCP Socket Queue» дашборда Node Exporter Full (rYdddlPWk).
# Очереди TCP-сокета: rx_queued (приложение не читает) и tx_queued (не отправляется).
#
# Единица: bytes. Серии: RX Queued (waiting to be read), TX Queued (waiting to be sent).
#
#   tcp-socket-queue.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-socket-queue.sh --selector '…' --since 6h --step 5m
#   tcp-socket-queue.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-socket-queue.sh
METRIC="network-netstat__tcp-socket-queue"
UNIT="bytes"
TITLE="Network Netstat / TCP Socket Queue"

read -r -d '' USAGE <<'EOF' || true
tcp-socket-queue.sh — Network Netstat / TCP Socket Queue.

Очереди TCP-сокета: rx_queued (приложение не читает) и tx_queued (не отправляется).

Единица: bytes. Серии: RX Queued (waiting to be read), TX Queued (waiting to be sent).

Использование:
  tcp-socket-queue.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-socket-queue.sh --selector '…' --since 6h --step 5m
  tcp-socket-queue.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'state="rx_queued_bytes"')"
SEL2="$(sel_with "$SEL" 'state="tx_queued_bytes"')"

EXPRS=(
  'plain|RX Queued (waiting to be read)|node_tcp_connection_states__SEL1__'
  'plain|TX Queued (waiting to be sent)|node_tcp_connection_states__SEL2__'
)

collect "${EXPRS[@]}"
render
