#!/usr/bin/env bash
# pids-number-and-limit.sh — System Processes / PIDs Number and Limit.
#
# Повторяет панель «PIDs Number and Limit» дашборда Node Exporter Full (rYdddlPWk).
# Занятые PID и максимальный лимит.
#
# Единица: short. Серии: Number of PIDs, PIDs limit.
#
#   pids-number-and-limit.sh --selector '{job="node",instance="node-exporter:9100"}'
#   pids-number-and-limit.sh --selector '…' --since 6h --step 5m
#   pids-number-and-limit.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=pids-number-and-limit.sh
METRIC="system-processes__pids-number-and-limit"
UNIT="short"
TITLE="System Processes / PIDs Number and Limit"

read -r -d '' USAGE <<'EOF' || true
pids-number-and-limit.sh — System Processes / PIDs Number and Limit.

Занятые PID и максимальный лимит.

Единица: short. Серии: Number of PIDs, PIDs limit.

Использование:
  pids-number-and-limit.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  pids-number-and-limit.sh --selector '…' --since 6h --step 5m
  pids-number-and-limit.sh --selector '…' --json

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
  'plain|Number of PIDs|node_processes_pids__SEL__'
  'plain|PIDs limit|node_processes_max_processes__SEL__'
)

collect "${EXPRS[@]}"
render
