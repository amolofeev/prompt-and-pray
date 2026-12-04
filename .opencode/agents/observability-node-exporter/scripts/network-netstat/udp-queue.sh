#!/usr/bin/env bash
# udp-queue.sh — Network Netstat / UDP Queue.
#
# Повторяет панель «UDP Queue» дашборда Node Exporter Full (rYdddlPWk).
# Очереди UDP rx/tx.
#
# Единица: short. Серии: UDP Rx in Queue, UDP Tx out Queue.
#
#   udp-queue.sh --selector '{job="node",instance="node-exporter:9100"}'
#   udp-queue.sh --selector '…' --since 6h --step 5m
#   udp-queue.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=udp-queue.sh
METRIC="network-netstat__udp-queue"
UNIT="short"
TITLE="Network Netstat / UDP Queue"

read -r -d '' USAGE <<'EOF' || true
udp-queue.sh — Network Netstat / UDP Queue.

Очереди UDP rx/tx.

Единица: short. Серии: UDP Rx in Queue, UDP Tx out Queue.

Использование:
  udp-queue.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  udp-queue.sh --selector '…' --since 6h --step 5m
  udp-queue.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'ip="v4",queue="rx"')"
SEL2="$(sel_with "$SEL" 'ip="v4",queue="tx"')"

EXPRS=(
  'plain|UDP Rx in Queue|node_udp_queues__SEL1__'
  'plain|UDP Tx out Queue|node_udp_queues__SEL2__'
)

collect "${EXPRS[@]}"
render
