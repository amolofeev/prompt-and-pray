#!/usr/bin/env bash
# network-operational-status.sh — Network Traffic / Network Operational Status.
#
# Повторяет панель «Network Operational Status» дашборда Node Exporter Full (rYdddlPWk).
# Статус линка: up/down (carrier) по интерфейсам.
#
# Единица: bool_yes_no. Серии: {{device}} - Physical link.
#
#   network-operational-status.sh --selector '{job="node",instance="node-exporter:9100"}'
#   network-operational-status.sh --selector '…' --since 6h --step 5m
#   network-operational-status.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=network-operational-status.sh
METRIC="network-traffic__network-operational-status"
UNIT="bool_yes_no"
TITLE="Network Traffic / Network Operational Status"

read -r -d '' USAGE <<'EOF' || true
network-operational-status.sh — Network Traffic / Network Operational Status.

Статус линка: up/down (carrier) по интерфейсам.

Единица: bool_yes_no. Серии: {{device}} - Physical link.

Использование:
  network-operational-status.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  network-operational-status.sh --selector '…' --since 6h --step 5m
  network-operational-status.sh --selector '…' --json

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
  'template|{{device}} - Physical link|node_network_carrier__SEL__'
)

collect "${EXPRS[@]}"
render
