#!/usr/bin/env bash
# icmp-errors.sh — Network Netstat / ICMP Errors.
#
# Повторяет панель «ICMP Errors» дашборда Node Exporter Full (rYdddlPWk).
# Входящие ICMP-ошибки в секунду.
#
# Единица: pps. Серии: ICMP Rx In.
#
#   icmp-errors.sh --selector '{job="node",instance="node-exporter:9100"}'
#   icmp-errors.sh --selector '…' --since 6h --step 5m
#   icmp-errors.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=icmp-errors.sh
METRIC="network-netstat__icmp-errors"
UNIT="pps"
TITLE="Network Netstat / ICMP Errors"

read -r -d '' USAGE <<'EOF' || true
icmp-errors.sh — Network Netstat / ICMP Errors.

Входящие ICMP-ошибки в секунду.

Единица: pps. Серии: ICMP Rx In.

Использование:
  icmp-errors.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  icmp-errors.sh --selector '…' --since 6h --step 5m
  icmp-errors.sh --selector '…' --json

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
  'plain|ICMP Rx In|rate(node_netstat_Icmp_InErrors__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
