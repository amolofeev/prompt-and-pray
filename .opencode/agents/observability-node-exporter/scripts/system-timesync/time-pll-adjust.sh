#!/usr/bin/env bash
# time-pll-adjust.sh — System Timesync / Time PLL Adjust.
#
# Повторяет панель «Time PLL Adjust» дашборда Node Exporter Full (rYdddlPWk).
# PLL time constant: скорость/стабильность подстройки часов.
#
# Единица: short. Серии: PLL Time Constant.
#
#   time-pll-adjust.sh --selector '{job="node",instance="node-exporter:9100"}'
#   time-pll-adjust.sh --selector '…' --since 6h --step 5m
#   time-pll-adjust.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=time-pll-adjust.sh
METRIC="system-timesync__time-pll-adjust"
UNIT="short"
TITLE="System Timesync / Time PLL Adjust"

read -r -d '' USAGE <<'EOF' || true
time-pll-adjust.sh — System Timesync / Time PLL Adjust.

PLL time constant: скорость/стабильность подстройки часов.

Единица: short. Серии: PLL Time Constant.

Использование:
  time-pll-adjust.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  time-pll-adjust.sh --selector '…' --since 6h --step 5m
  time-pll-adjust.sh --selector '…' --json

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
  'plain|PLL Time Constant|node_timex_loop_time_constant__SEL__'
)

collect "${EXPRS[@]}"
render
