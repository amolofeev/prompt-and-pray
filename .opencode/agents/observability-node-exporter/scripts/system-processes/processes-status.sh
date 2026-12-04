#!/usr/bin/env bash
# processes-status.sh — System Processes / Processes Status.
#
# Повторяет панель «Processes Status» дашборда Node Exporter Full (rYdddlPWk).
# Процессы: blocked (ждут IO) и running (готовы к CPU).
#
# Единица: short. Серии: Blocked (I/O Wait), Runnable (Ready for CPU).
#
#   processes-status.sh --selector '{job="node",instance="node-exporter:9100"}'
#   processes-status.sh --selector '…' --since 6h --step 5m
#   processes-status.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=processes-status.sh
METRIC="system-processes__processes-status"
UNIT="short"
TITLE="System Processes / Processes Status"

read -r -d '' USAGE <<'EOF' || true
processes-status.sh — System Processes / Processes Status.

Процессы: blocked (ждут IO) и running (готовы к CPU).

Единица: short. Серии: Blocked (I/O Wait), Runnable (Ready for CPU).

Использование:
  processes-status.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  processes-status.sh --selector '…' --since 6h --step 5m
  processes-status.sh --selector '…' --json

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
  'plain|Blocked (I/O Wait)|node_procs_blocked__SEL__'
  'plain|Runnable (Ready for CPU)|node_procs_running__SEL__'
)

collect "${EXPRS[@]}"
render
