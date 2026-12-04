#!/usr/bin/env bash
# power-supply.sh — Hardware Misc / Power Supply.
#
# Повторяет панель «Power Supply» дашборда Node Exporter Full (rYdddlPWk).
# Онлайн-статус блоков питания (1 = активен).
#
# Единица: bool_yes_no. Серии: {{ power_supply }} online.
#
#   power-supply.sh --selector '{job="node",instance="node-exporter:9100"}'
#   power-supply.sh --selector '…' --since 6h --step 5m
#   power-supply.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=power-supply.sh
METRIC="hardware-misc__power-supply"
UNIT="bool_yes_no"
TITLE="Hardware Misc / Power Supply"

read -r -d '' USAGE <<'EOF' || true
power-supply.sh — Hardware Misc / Power Supply.

Онлайн-статус блоков питания (1 = активен).

Единица: bool_yes_no. Серии: {{ power_supply }} online.

Использование:
  power-supply.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  power-supply.sh --selector '…' --since 6h --step 5m
  power-supply.sh --selector '…' --json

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
  'template|{{ power_supply }} online|node_power_supply_online__SEL__'
)

collect "${EXPRS[@]}"
render
