#!/usr/bin/env bash
# instantaneous-queue-size.sh — Storage Disk / Instantaneous Queue Size.
#
# Повторяет панель «Instantaneous Queue Size» дашборда Node Exporter Full (rYdddlPWk).
# Мгновенное число запросов в очереди диска.
#
# Единица: none. Серии: {{device}}.
#
#   instantaneous-queue-size.sh --selector '{job="node",instance="node-exporter:9100"}'
#   instantaneous-queue-size.sh --selector '…' --since 6h --step 5m
#   instantaneous-queue-size.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=instantaneous-queue-size.sh
METRIC="storage-disk__instantaneous-queue-size"
UNIT="none"
TITLE="Storage Disk / Instantaneous Queue Size"

read -r -d '' USAGE <<'EOF' || true
instantaneous-queue-size.sh — Storage Disk / Instantaneous Queue Size.

Мгновенное число запросов в очереди диска.

Единица: none. Серии: {{device}}.

Использование:
  instantaneous-queue-size.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  instantaneous-queue-size.sh --selector '…' --since 6h --step 5m
  instantaneous-queue-size.sh --selector '…' --json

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
  'template|{{device}}|node_disk_io_now__SEL__'
)

collect "${EXPRS[@]}"
render
