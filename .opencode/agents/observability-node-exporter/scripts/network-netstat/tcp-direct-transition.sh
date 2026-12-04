#!/usr/bin/env bash
# tcp-direct-transition.sh — Network Netstat / TCP Direct Transition.
#
# Повторяет панель «TCP Direct Transition» дашборда Node Exporter Full (rYdddlPWk).
# Открытия TCP: активные (исходящие) и пассивные (входящие) в секунду.
#
# Единица: eps. Серии: Active Opens, Passive Opens.
#
#   tcp-direct-transition.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-direct-transition.sh --selector '…' --since 6h --step 5m
#   tcp-direct-transition.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-direct-transition.sh
METRIC="network-netstat__tcp-direct-transition"
UNIT="eps"
TITLE="Network Netstat / TCP Direct Transition"

read -r -d '' USAGE <<'EOF' || true
tcp-direct-transition.sh — Network Netstat / TCP Direct Transition.

Открытия TCP: активные (исходящие) и пассивные (входящие) в секунду.

Единица: eps. Серии: Active Opens, Passive Opens.

Использование:
  tcp-direct-transition.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-direct-transition.sh --selector '…' --since 6h --step 5m
  tcp-direct-transition.sh --selector '…' --json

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
  'plain|Active Opens|rate(node_netstat_Tcp_ActiveOpens__SEL__[__RATE__])'
  'plain|Passive Opens|rate(node_netstat_Tcp_PassiveOpens__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
