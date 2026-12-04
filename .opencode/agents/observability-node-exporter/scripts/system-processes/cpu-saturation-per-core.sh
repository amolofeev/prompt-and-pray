#!/usr/bin/env bash
# cpu-saturation-per-core.sh — System Processes / CPU Saturation per Core.
#
# Повторяет панель «CPU Saturation per Core» дашборда Node Exporter Full (rYdddlPWk).
# Насыщение CPU по ядрам: доля ожидания в очереди от (running+waiting).
#
# Единица: percentunit. Серии: CPU {{cpu}}.
#
#   cpu-saturation-per-core.sh --selector '{job="node",instance="node-exporter:9100"}'
#   cpu-saturation-per-core.sh --selector '…' --since 6h --step 5m
#   cpu-saturation-per-core.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=cpu-saturation-per-core.sh
METRIC="system-processes__cpu-saturation-per-core"
UNIT="percentunit"
TITLE="System Processes / CPU Saturation per Core"

read -r -d '' USAGE <<'EOF' || true
cpu-saturation-per-core.sh — System Processes / CPU Saturation per Core.

Насыщение CPU по ядрам: доля ожидания в очереди от (running+waiting).

Единица: percentunit. Серии: CPU {{cpu}}.

Использование:
  cpu-saturation-per-core.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  cpu-saturation-per-core.sh --selector '…' --since 6h --step 5m
  cpu-saturation-per-core.sh --selector '…' --json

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
  'template|CPU {{cpu}}|((rate(node_schedstat_running_seconds_total__SEL__[__RATE__]) + rate(node_schedstat_waiting_seconds_total__SEL__[__RATE__])) > bool 0) * (rate(node_schedstat_waiting_seconds_total__SEL__[__RATE__]) / (rate(node_schedstat_running_seconds_total__SEL__[__RATE__]) + rate(node_schedstat_waiting_seconds_total__SEL__[__RATE__])))'
)

collect "${EXPRS[@]}"
render
