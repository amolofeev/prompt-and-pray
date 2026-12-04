#!/usr/bin/env bash
# network-saturation.sh — CPU / Memory / Net / Disk / Network Saturation.
#
# Повторяет панель «Network Saturation» дашборда Node Exporter Full (rYdddlPWk).
# Насыщение интерфейса: доля от максимальной скорости линка (rx/tx).
#
# Единица: percentunit. Серии: {{device}} - Rx in, {{device}} - Tx out.
#
#   network-saturation.sh --selector '{job="node",instance="node-exporter:9100"}'
#   network-saturation.sh --selector '…' --since 6h --step 5m
#   network-saturation.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=network-saturation.sh
METRIC="cpu-memory-net-disk__network-saturation"
UNIT="percentunit"
TITLE="CPU / Memory / Net / Disk / Network Saturation"

read -r -d '' USAGE <<'EOF' || true
network-saturation.sh — CPU / Memory / Net / Disk / Network Saturation.

Насыщение интерфейса: доля от максимальной скорости линка (rx/tx).

Единица: percentunit. Серии: {{device}} - Rx in, {{device}} - Tx out.

Использование:
  network-saturation.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  network-saturation.sh --selector '…' --since 6h --step 5m
  network-saturation.sh --selector '…' --json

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
  'template|{{device}} - Rx in|(node_network_speed_bytes__SEL__ > bool 0) * (rate(node_network_receive_bytes_total__SEL__[__RATE__]) / node_network_speed_bytes__SEL__)'
  'template|{{device}} - Tx out|(node_network_speed_bytes__SEL__ > bool 0) * (rate(node_network_transmit_bytes_total__SEL__[__RATE__]) / node_network_speed_bytes__SEL__)'
)

collect "${EXPRS[@]}"
render
