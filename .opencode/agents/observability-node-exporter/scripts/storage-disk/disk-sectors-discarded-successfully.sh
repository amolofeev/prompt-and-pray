#!/usr/bin/env bash
# disk-sectors-discarded-successfully.sh — Storage Disk / Disk Sectors Discarded Successfully.
#
# Повторяет панель «Disk Sectors Discarded Successfully» дашборда Node Exporter Full (rYdddlPWk).
# Секторы, успешно сброшенные (TRIM) в секунду.
#
# Единица: short. Серии: {{device}}.
#
#   disk-sectors-discarded-successfully.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-sectors-discarded-successfully.sh --selector '…' --since 6h --step 5m
#   disk-sectors-discarded-successfully.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-sectors-discarded-successfully.sh
METRIC="storage-disk__disk-sectors-discarded-successfully"
UNIT="short"
TITLE="Storage Disk / Disk Sectors Discarded Successfully"

read -r -d '' USAGE <<'EOF' || true
disk-sectors-discarded-successfully.sh — Storage Disk / Disk Sectors Discarded Successfully.

Секторы, успешно сброшенные (TRIM) в секунду.

Единица: short. Серии: {{device}}.

Использование:
  disk-sectors-discarded-successfully.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-sectors-discarded-successfully.sh --selector '…' --since 6h --step 5m
  disk-sectors-discarded-successfully.sh --selector '…' --json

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
  'template|{{device}}|rate(node_disk_discarded_sectors_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
