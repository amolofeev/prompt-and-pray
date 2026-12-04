#!/usr/bin/env bash
# processes-forks.sh — System Processes / Processes Forks.
#
# Повторяет панель «Processes Forks» дашборда Node Exporter Full (rYdddlPWk).
# Форки: скорость создания процессов в секунду.
#
# Единица: ops. Серии: Process Forks per second.
#
#   processes-forks.sh --selector '{job="node",instance="node-exporter:9100"}'
#   processes-forks.sh --selector '…' --since 6h --step 5m
#   processes-forks.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=processes-forks.sh
METRIC="system-processes__processes-forks"
UNIT="ops"
TITLE="System Processes / Processes Forks"

read -r -d '' USAGE <<'EOF' || true
processes-forks.sh — System Processes / Processes Forks.

Форки: скорость создания процессов в секунду.

Единица: ops. Серии: Process Forks per second.

Использование:
  processes-forks.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  processes-forks.sh --selector '…' --since 6h --step 5m
  processes-forks.sh --selector '…' --json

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
  'plain|Process Forks per second|rate(node_forks_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
