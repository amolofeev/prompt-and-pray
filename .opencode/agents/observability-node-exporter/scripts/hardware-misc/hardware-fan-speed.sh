#!/usr/bin/env bash
# hardware-fan-speed.sh — Hardware Misc / Hardware Fan Speed.
#
# Повторяет панель «Hardware Fan Speed» дашборда Node Exporter Full (rYdddlPWk).
# Обороты вентиляторов (RPM) из hwmon.
#
# Единица: rotrpm. Серии: {{ chip_name }} {{ sensor }}.
#
#   hardware-fan-speed.sh --selector '{job="node",instance="node-exporter:9100"}'
#   hardware-fan-speed.sh --selector '…' --since 6h --step 5m
#   hardware-fan-speed.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=hardware-fan-speed.sh
METRIC="hardware-misc__hardware-fan-speed"
UNIT="rotrpm"
TITLE="Hardware Misc / Hardware Fan Speed"

read -r -d '' USAGE <<'EOF' || true
hardware-fan-speed.sh — Hardware Misc / Hardware Fan Speed.

Обороты вентиляторов (RPM) из hwmon.

Единица: rotrpm. Серии: {{ chip_name }} {{ sensor }}.

Использование:
  hardware-fan-speed.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  hardware-fan-speed.sh --selector '…' --since 6h --step 5m
  hardware-fan-speed.sh --selector '…' --json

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
  'template|{{ chip_name }} {{ sensor }}|node_hwmon_fan_rpm__SEL__ * on(chip) group_left(chip_name) node_hwmon_chip_names__SEL__'
)

collect "${EXPRS[@]}"
render
