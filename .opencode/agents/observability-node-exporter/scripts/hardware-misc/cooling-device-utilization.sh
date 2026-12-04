#!/usr/bin/env bash
# cooling-device-utilization.sh — Hardware Misc / Cooling Device Utilization.
#
# Повторяет панель «Cooling Device Utilization» дашборда Node Exporter Full (rYdddlPWk).
# Загрузка кулеров (fan/throttle) относительно максимума, %.
#
# Единица: percent. Серии: {{name}} - {{type}}.
#
#   cooling-device-utilization.sh --selector '{job="node",instance="node-exporter:9100"}'
#   cooling-device-utilization.sh --selector '…' --since 6h --step 5m
#   cooling-device-utilization.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=cooling-device-utilization.sh
METRIC="hardware-misc__cooling-device-utilization"
UNIT="percent"
TITLE="Hardware Misc / Cooling Device Utilization"

read -r -d '' USAGE <<'EOF' || true
cooling-device-utilization.sh — Hardware Misc / Cooling Device Utilization.

Загрузка кулеров (fan/throttle) относительно максимума, %.

Единица: percent. Серии: {{name}} - {{type}}.

Использование:
  cooling-device-utilization.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  cooling-device-utilization.sh --selector '…' --since 6h --step 5m
  cooling-device-utilization.sh --selector '…' --json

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
  'template|{{name}} - {{type}}|(node_cooling_device_max_state__SEL__ > bool 0) * (100 * node_cooling_device_cur_state__SEL__ / node_cooling_device_max_state__SEL__)'
)

collect "${EXPRS[@]}"
render
