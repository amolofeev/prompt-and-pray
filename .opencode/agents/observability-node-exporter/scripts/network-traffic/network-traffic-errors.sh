#!/usr/bin/env bash
# network-traffic-errors.sh — Network Traffic / Network Traffic Errors.
#
# Повторяет панель «Network Traffic Errors» дашборда Node Exporter Full (rYdddlPWk).
# Ошибки пакетов rx/tx в секунду.
#
# Единица: pps. Серии: {{device}} - Rx in, {{device}} - Tx out.
#
#   network-traffic-errors.sh --selector '{job="node",instance="node-exporter:9100"}'
#   network-traffic-errors.sh --selector '…' --since 6h --step 5m
#   network-traffic-errors.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=network-traffic-errors.sh
METRIC="network-traffic__network-traffic-errors"
UNIT="pps"
TITLE="Network Traffic / Network Traffic Errors"

read -r -d '' USAGE <<'EOF' || true
network-traffic-errors.sh — Network Traffic / Network Traffic Errors.

Ошибки пакетов rx/tx в секунду.

Единица: pps. Серии: {{device}} - Rx in, {{device}} - Tx out.

Использование:
  network-traffic-errors.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  network-traffic-errors.sh --selector '…' --since 6h --step 5m
  network-traffic-errors.sh --selector '…' --json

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
  'template|{{device}} - Rx in|rate(node_network_receive_errs_total__SEL__[__RATE__])'
  'template|{{device}} - Tx out|rate(node_network_transmit_errs_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
