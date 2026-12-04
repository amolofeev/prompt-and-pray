#!/usr/bin/env bash
# network-traffic-by-packets.sh — Network Traffic / Network Traffic by Packets.
#
# Повторяет панель «Network Traffic by Packets» дашборда Node Exporter Full (rYdddlPWk).
# Пакеты rx/tx в секунду по интерфейсам.
#
# Единица: pps. Серии: {{device}} - Rx in, {{device}} - Tx out.
#
#   network-traffic-by-packets.sh --selector '{job="node",instance="node-exporter:9100"}'
#   network-traffic-by-packets.sh --selector '…' --since 6h --step 5m
#   network-traffic-by-packets.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=network-traffic-by-packets.sh
METRIC="network-traffic__network-traffic-by-packets"
UNIT="pps"
TITLE="Network Traffic / Network Traffic by Packets"

read -r -d '' USAGE <<'EOF' || true
network-traffic-by-packets.sh — Network Traffic / Network Traffic by Packets.

Пакеты rx/tx в секунду по интерфейсам.

Единица: pps. Серии: {{device}} - Rx in, {{device}} - Tx out.

Использование:
  network-traffic-by-packets.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  network-traffic-by-packets.sh --selector '…' --since 6h --step 5m
  network-traffic-by-packets.sh --selector '…' --json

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
  'template|{{device}} - Rx in|rate(node_network_receive_packets_total__SEL__[__RATE__])'
  'template|{{device}} - Tx out|rate(node_network_transmit_packets_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
