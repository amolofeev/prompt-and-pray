#!/usr/bin/env bash
# network-traffic-basic.sh — Basic CPU / Mem / Net / Disk / Network Traffic Basic.
#
# Повторяет панель «Network Traffic Basic» дашборда Node Exporter Full (rYdddlPWk).
# Сетевой трафик по интерфейсам: rx/tx в бит/с.
#
# Единица: bps. Серии: Rx {{device}}, Tx {{device}}.
#
#   network-traffic-basic.sh --selector '{job="node",instance="node-exporter:9100"}'
#   network-traffic-basic.sh --selector '…' --since 6h --step 5m
#   network-traffic-basic.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=network-traffic-basic.sh
METRIC="basic__network-traffic-basic"
UNIT="bps"
TITLE="Basic CPU / Mem / Net / Disk / Network Traffic Basic"

read -r -d '' USAGE <<'EOF' || true
network-traffic-basic.sh — Basic CPU / Mem / Net / Disk / Network Traffic Basic.

Сетевой трафик по интерфейсам: rx/tx в бит/с.

Единица: bps. Серии: Rx {{device}}, Tx {{device}}.

Использование:
  network-traffic-basic.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  network-traffic-basic.sh --selector '…' --since 6h --step 5m
  network-traffic-basic.sh --selector '…' --json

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
  'template|Rx {{device}}|rate(node_network_receive_bytes_total__SEL__[__RATE__])*8'
  'template|Tx {{device}}|rate(node_network_transmit_bytes_total__SEL__[__RATE__])*8'
)

collect "${EXPRS[@]}"
render
