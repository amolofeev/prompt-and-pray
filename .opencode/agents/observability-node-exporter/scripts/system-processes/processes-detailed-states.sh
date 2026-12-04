#!/usr/bin/env bash
# processes-detailed-states.sh — System Processes / Processes Detailed States.
#
# Повторяет панель «Processes Detailed States» дашборда Node Exporter Full (rYdddlPWk).
# Процессы по состояниям (running/sleeping/zombie); нужен collector.processes.
#
# Единица: short. Серии: {{ state }}.
#
#   processes-detailed-states.sh --selector '{job="node",instance="node-exporter:9100"}'
#   processes-detailed-states.sh --selector '…' --since 6h --step 5m
#   processes-detailed-states.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=processes-detailed-states.sh
METRIC="system-processes__processes-detailed-states"
UNIT="short"
TITLE="System Processes / Processes Detailed States"

read -r -d '' USAGE <<'EOF' || true
processes-detailed-states.sh — System Processes / Processes Detailed States.

Процессы по состояниям (running/sleeping/zombie); нужен collector.processes.

Единица: short. Серии: {{ state }}.

Использование:
  processes-detailed-states.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  processes-detailed-states.sh --selector '…' --since 6h --step 5m
  processes-detailed-states.sh --selector '…' --json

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
  'template|{{ state }}|node_processes_state__SEL__'
)

collect "${EXPRS[@]}"
render
