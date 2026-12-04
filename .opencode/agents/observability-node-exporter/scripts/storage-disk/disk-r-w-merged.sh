#!/usr/bin/env bash
# disk-r-w-merged.sh — Storage Disk / Disk R/W Merged.
#
# Повторяет панель «Disk R/W Merged» дашборда Node Exporter Full (rYdddlPWk).
# Слитые (merged) запросы чтения/записи в секунду.
#
# Единица: iops. Серии: {{device}} - Read, {{device}} - Write.
#
#   disk-r-w-merged.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-r-w-merged.sh --selector '…' --since 6h --step 5m
#   disk-r-w-merged.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-r-w-merged.sh
METRIC="storage-disk__disk-r-w-merged"
UNIT="iops"
TITLE="Storage Disk / Disk R/W Merged"

read -r -d '' USAGE <<'EOF' || true
disk-r-w-merged.sh — Storage Disk / Disk R/W Merged.

Слитые (merged) запросы чтения/записи в секунду.

Единица: iops. Серии: {{device}} - Read, {{device}} - Write.

Использование:
  disk-r-w-merged.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-r-w-merged.sh --selector '…' --since 6h --step 5m
  disk-r-w-merged.sh --selector '…' --json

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
  'template|{{device}} - Read|rate(node_disk_reads_merged_total__SEL__[__RATE__])'
  'template|{{device}} - Write|rate(node_disk_writes_merged_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
