#!/usr/bin/env bash
# threads-number-and-limit.sh — System Processes / Threads Number and Limit.
#
# Повторяет панель «Threads Number and Limit» дашборда Node Exporter Full (rYdddlPWk).
# Занятые потоки и максимальный лимит потоков.
#
# Единица: short. Серии: Allocated threads, Threads limit.
#
#   threads-number-and-limit.sh --selector '{job="node",instance="node-exporter:9100"}'
#   threads-number-and-limit.sh --selector '…' --since 6h --step 5m
#   threads-number-and-limit.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=threads-number-and-limit.sh
METRIC="system-processes__threads-number-and-limit"
UNIT="short"
TITLE="System Processes / Threads Number and Limit"

read -r -d '' USAGE <<'EOF' || true
threads-number-and-limit.sh — System Processes / Threads Number and Limit.

Занятые потоки и максимальный лимит потоков.

Единица: short. Серии: Allocated threads, Threads limit.

Использование:
  threads-number-and-limit.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  threads-number-and-limit.sh --selector '…' --since 6h --step 5m
  threads-number-and-limit.sh --selector '…' --json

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
  'plain|Allocated threads|node_processes_threads__SEL__'
  'plain|Threads limit|node_processes_max_threads__SEL__'
)

collect "${EXPRS[@]}"
render
