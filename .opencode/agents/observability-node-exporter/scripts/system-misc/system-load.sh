#!/usr/bin/env bash
# system-load.sh — System Misc / System Load.
#
# Повторяет панель «System Load» дашборда Node Exporter Full (rYdddlPWk).
# Load average 1/5/15 минут и число ядер для сравнения.
#
# Единица: short. Серии: Load 1m, Load 5m, Load 15m, CPU Core Count.
#
#   system-load.sh --selector '{job="node",instance="node-exporter:9100"}'
#   system-load.sh --selector '…' --since 6h --step 5m
#   system-load.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=system-load.sh
METRIC="system-misc__system-load"
UNIT="short"
TITLE="System Misc / System Load"

read -r -d '' USAGE <<'EOF' || true
system-load.sh — System Misc / System Load.

Load average 1/5/15 минут и число ядер для сравнения.

Единица: short. Серии: Load 1m, Load 5m, Load 15m, CPU Core Count.

Использование:
  system-load.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  system-load.sh --selector '…' --since 6h --step 5m
  system-load.sh --selector '…' --json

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
  'plain|Load 1m|node_load1__SEL__'
  'plain|Load 5m|node_load5__SEL__'
  'plain|Load 15m|node_load15__SEL__'
  'plain|CPU Core Count|count by (instance)(count(node_cpu_seconds_total__SEL__) by (cpu))'
)

collect "${EXPRS[@]}"
render
