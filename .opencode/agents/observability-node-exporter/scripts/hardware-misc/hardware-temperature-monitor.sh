#!/usr/bin/env bash
# hardware-temperature-monitor.sh — Hardware Misc / Hardware Temperature Monitor.
#
# Повторяет панель «Hardware Temperature Monitor» дашборда Node Exporter Full (rYdddlPWk).
# Температуры сенсоров hwmon и критические пороги.
#
# Единица: celsius. Серии: {{ chip_name }} {{ sensor }}, {{ chip_name }} {{ sensor }} Critical.
#
#   hardware-temperature-monitor.sh --selector '{job="node",instance="node-exporter:9100"}'
#   hardware-temperature-monitor.sh --selector '…' --since 6h --step 5m
#   hardware-temperature-monitor.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=hardware-temperature-monitor.sh
METRIC="hardware-misc__hardware-temperature-monitor"
UNIT="celsius"
TITLE="Hardware Misc / Hardware Temperature Monitor"

read -r -d '' USAGE <<'EOF' || true
hardware-temperature-monitor.sh — Hardware Misc / Hardware Temperature Monitor.

Температуры сенсоров hwmon и критические пороги.

Единица: celsius. Серии: {{ chip_name }} {{ sensor }}, {{ chip_name }} {{ sensor }} Critical.

Использование:
  hardware-temperature-monitor.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  hardware-temperature-monitor.sh --selector '…' --since 6h --step 5m
  hardware-temperature-monitor.sh --selector '…' --json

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
  'template|{{ chip_name }} {{ sensor }}|node_hwmon_temp_celsius__SEL__ * on(chip) group_left(chip_name) node_hwmon_chip_names__SEL__'
  'template|{{ chip_name }} {{ sensor }} Critical|node_hwmon_temp_crit_celsius__SEL__ * on(chip) group_left(chip_name) node_hwmon_chip_names__SEL__'
)

collect "${EXPRS[@]}"
render
