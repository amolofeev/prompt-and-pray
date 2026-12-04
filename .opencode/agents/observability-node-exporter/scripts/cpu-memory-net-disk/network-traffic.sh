#!/usr/bin/env bash
# network-traffic.sh — CPU / Memory / Net / Disk / Network Traffic.
#
# Повторяет панель «Network Traffic» дашборда Node Exporter Full (rYdddlPWk).
# Сетевой трафик rx/tx по интерфейсам в бит/с.
#
# Единица: bps. Серии: {{device}} - Rx in, {{device}} - Tx out.
#
#   network-traffic.sh --selector '{job="node",instance="node-exporter:9100"}'
#   network-traffic.sh --selector '…' --since 6h --step 5m
#   network-traffic.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=network-traffic.sh
METRIC="cpu-memory-net-disk__network-traffic"
UNIT="bps"
TITLE="CPU / Memory / Net / Disk / Network Traffic"

read -r -d '' USAGE <<'EOF' || true
network-traffic.sh — CPU / Memory / Net / Disk / Network Traffic.

Сетевой трафик rx/tx по интерфейсам в бит/с.

Единица: bps. Серии: {{device}} - Rx in, {{device}} - Tx out.

Использование:
  network-traffic.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  network-traffic.sh --selector '…' --since 6h --step 5m
  network-traffic.sh --selector '…' --json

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
  'template|{{device}} - Rx in|rate(node_network_receive_bytes_total__SEL__[__RATE__])*8'
  'template|{{device}} - Tx out|rate(node_network_transmit_bytes_total__SEL__[__RATE__])*8'
)

collect "${EXPRS[@]}"
render
