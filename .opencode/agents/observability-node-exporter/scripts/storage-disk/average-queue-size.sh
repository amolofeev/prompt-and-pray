#!/usr/bin/env bash
# average-queue-size.sh — Storage Disk / Average Queue Size.
#
# Повторяет панель «Average Queue Size» дашборда Node Exporter Full (rYdddlPWk).
# Средняя длина очереди запросов к диску.
#
# Единица: none. Серии: {{device}}.
#
#   average-queue-size.sh --selector '{job="node",instance="node-exporter:9100"}'
#   average-queue-size.sh --selector '…' --since 6h --step 5m
#   average-queue-size.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=average-queue-size.sh
METRIC="storage-disk__average-queue-size"
UNIT="none"
TITLE="Storage Disk / Average Queue Size"

read -r -d '' USAGE <<'EOF' || true
average-queue-size.sh — Storage Disk / Average Queue Size.

Средняя длина очереди запросов к диску.

Единица: none. Серии: {{device}}.

Использование:
  average-queue-size.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  average-queue-size.sh --selector '…' --since 6h --step 5m
  average-queue-size.sh --selector '…' --json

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
  'template|{{device}}|rate(node_disk_io_time_weighted_seconds_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
