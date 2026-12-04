#!/usr/bin/env bash
# softnet-rps.sh — Network Sockstat / Softnet RPS.
#
# Повторяет панель «Softnet RPS» дашборда Node Exporter Full (rYdddlPWk).
# RPS: пакеты, обработанные/дропнутые по CPU.
#
# Единица: pps. Серии: CPU {{cpu}} - Processed, CPU {{cpu}} - Dropped.
#
#   softnet-rps.sh --selector '{job="node",instance="node-exporter:9100"}'
#   softnet-rps.sh --selector '…' --since 6h --step 5m
#   softnet-rps.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=softnet-rps.sh
METRIC="network-sockstat__softnet-rps"
UNIT="pps"
TITLE="Network Sockstat / Softnet RPS"

read -r -d '' USAGE <<'EOF' || true
softnet-rps.sh — Network Sockstat / Softnet RPS.

RPS: пакеты, обработанные/дропнутые по CPU.

Единица: pps. Серии: CPU {{cpu}} - Processed, CPU {{cpu}} - Dropped.

Использование:
  softnet-rps.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  softnet-rps.sh --selector '…' --since 6h --step 5m
  softnet-rps.sh --selector '…' --json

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
  'template|CPU {{cpu}} - Processed|rate(node_softnet_received_rps_total__SEL__[__RATE__])'
  'template|CPU {{cpu}} - Dropped|rate(node_softnet_flow_limit_count_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
