#!/usr/bin/env bash
# time-synchronized-drift.sh — System Timesync / Time Synchronized Drift.
#
# Повторяет панель «Time Synchronized Drift» дашборда Node Exporter Full (rYdddlPWk).
# Дрейф часов: оценённая и максимальная ошибка, смещение относительно эталона.
#
# Единица: s. Серии: Estimated error, Offset local vs reference, Maximum error.
#
#   time-synchronized-drift.sh --selector '{job="node",instance="node-exporter:9100"}'
#   time-synchronized-drift.sh --selector '…' --since 6h --step 5m
#   time-synchronized-drift.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=time-synchronized-drift.sh
METRIC="system-timesync__time-synchronized-drift"
UNIT="s"
TITLE="System Timesync / Time Synchronized Drift"

read -r -d '' USAGE <<'EOF' || true
time-synchronized-drift.sh — System Timesync / Time Synchronized Drift.

Дрейф часов: оценённая и максимальная ошибка, смещение относительно эталона.

Единица: s. Серии: Estimated error, Offset local vs reference, Maximum error.

Использование:
  time-synchronized-drift.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  time-synchronized-drift.sh --selector '…' --since 6h --step 5m
  time-synchronized-drift.sh --selector '…' --json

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
  'plain|Estimated error|node_timex_estimated_error_seconds__SEL__'
  'plain|Offset local vs reference|node_timex_offset_seconds__SEL__'
  'plain|Maximum error|node_timex_maxerror_seconds__SEL__'
)

collect "${EXPRS[@]}"
render
