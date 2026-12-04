#!/usr/bin/env bash
# disk-ops-discards-flush.sh — Storage Disk / Disk Ops Discards / Flush.
#
# Повторяет панель «Disk Ops Discards / Flush» дашборда Node Exporter Full (rYdddlPWk).
# Операции TRIM и flush в секунду.
#
# Единица: ops. Серии: {{device}} - Discards completed, {{device}} - Discards merged, {{device}} - Flush.
#
#   disk-ops-discards-flush.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-ops-discards-flush.sh --selector '…' --since 6h --step 5m
#   disk-ops-discards-flush.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-ops-discards-flush.sh
METRIC="storage-disk__disk-ops-discards-flush"
UNIT="ops"
TITLE="Storage Disk / Disk Ops Discards / Flush"

read -r -d '' USAGE <<'EOF' || true
disk-ops-discards-flush.sh — Storage Disk / Disk Ops Discards / Flush.

Операции TRIM и flush в секунду.

Единица: ops. Серии: {{device}} - Discards completed, {{device}} - Discards merged, {{device}} - Flush.

Использование:
  disk-ops-discards-flush.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-ops-discards-flush.sh --selector '…' --since 6h --step 5m
  disk-ops-discards-flush.sh --selector '…' --json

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
  'template|{{device}} - Discards completed|rate(node_disk_discards_completed_total__SEL__[__RATE__])'
  'template|{{device}} - Discards merged|rate(node_disk_discards_merged_total__SEL__[__RATE__])'
  'template|{{device}} - Flush|rate(node_disk_flush_requests_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
