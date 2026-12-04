#!/usr/bin/env bash
# sockstat-tcp.sh — Network Sockstat / Sockstat TCP.
#
# Повторяет панель «Sockstat TCP» дашборда Node Exporter Full (rYdddlPWk).
# TCP-сокеты: allocated, in-use, orphan, TIME_WAIT.
#
# Единица: short. Серии: Allocated Sockets, In-Use Sockets, Orphaned Sockets, TIME_WAIT Sockets.
#
#   sockstat-tcp.sh --selector '{job="node",instance="node-exporter:9100"}'
#   sockstat-tcp.sh --selector '…' --since 6h --step 5m
#   sockstat-tcp.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=sockstat-tcp.sh
METRIC="network-sockstat__sockstat-tcp"
UNIT="short"
TITLE="Network Sockstat / Sockstat TCP"

read -r -d '' USAGE <<'EOF' || true
sockstat-tcp.sh — Network Sockstat / Sockstat TCP.

TCP-сокеты: allocated, in-use, orphan, TIME_WAIT.

Единица: short. Серии: Allocated Sockets, In-Use Sockets, Orphaned Sockets, TIME_WAIT Sockets.

Использование:
  sockstat-tcp.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  sockstat-tcp.sh --selector '…' --since 6h --step 5m
  sockstat-tcp.sh --selector '…' --json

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
  'plain|Allocated Sockets|node_sockstat_TCP_alloc__SEL__'
  'plain|In-Use Sockets|node_sockstat_TCP_inuse__SEL__'
  'plain|Orphaned Sockets|node_sockstat_TCP_orphan__SEL__'
  'plain|TIME_WAIT Sockets|node_sockstat_TCP_tw__SEL__'
)

collect "${EXPRS[@]}"
render
