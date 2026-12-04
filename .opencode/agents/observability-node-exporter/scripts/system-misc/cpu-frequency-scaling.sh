#!/usr/bin/env bash
# cpu-frequency-scaling.sh — System Misc / CPU Frequency Scaling.
#
# Повторяет панель «CPU Frequency Scaling» дашборда Node Exporter Full (rYdddlPWk).
# Частоты CPU по ядрам и разрешённые min/max.
#
# Единица: hertz. Серии: CPU {{ cpu }}, Max, Min.
#
#   cpu-frequency-scaling.sh --selector '{job="node",instance="node-exporter:9100"}'
#   cpu-frequency-scaling.sh --selector '…' --since 6h --step 5m
#   cpu-frequency-scaling.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=cpu-frequency-scaling.sh
METRIC="system-misc__cpu-frequency-scaling"
UNIT="hertz"
TITLE="System Misc / CPU Frequency Scaling"

read -r -d '' USAGE <<'EOF' || true
cpu-frequency-scaling.sh — System Misc / CPU Frequency Scaling.

Частоты CPU по ядрам и разрешённые min/max.

Единица: hertz. Серии: CPU {{ cpu }}, Max, Min.

Использование:
  cpu-frequency-scaling.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  cpu-frequency-scaling.sh --selector '…' --since 6h --step 5m
  cpu-frequency-scaling.sh --selector '…' --json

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
  'template|CPU {{ cpu }}|node_cpu_scaling_frequency_hertz__SEL__'
  'plain|Max|avg by (instance)(node_cpu_scaling_frequency_max_hertz__SEL__)'
  'plain|Min|avg by (instance)(node_cpu_scaling_frequency_min_hertz__SEL__)'
)

collect "${EXPRS[@]}"
render
