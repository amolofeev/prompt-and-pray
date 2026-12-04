#!/usr/bin/env bash
# disk-read-write-data.sh — Storage Disk / Disk Read/Write Data.
#
# Повторяет панель «Disk Read/Write Data» дашборда Node Exporter Full (rYdddlPWk).
# Байты чтения/записи с диска в секунду.
#
# Единица: Bps. Серии: {{device}} - Read, {{device}} - Write.
#
#   disk-read-write-data.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-read-write-data.sh --selector '…' --since 6h --step 5m
#   disk-read-write-data.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-read-write-data.sh
METRIC="storage-disk__disk-read-write-data"
UNIT="Bps"
TITLE="Storage Disk / Disk Read/Write Data"

read -r -d '' USAGE <<'EOF' || true
disk-read-write-data.sh — Storage Disk / Disk Read/Write Data.

Байты чтения/записи с диска в секунду.

Единица: Bps. Серии: {{device}} - Read, {{device}} - Write.

Использование:
  disk-read-write-data.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-read-write-data.sh --selector '…' --since 6h --step 5m
  disk-read-write-data.sh --selector '…' --json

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
  'template|{{device}} - Read|rate(node_disk_read_bytes_total__SEL__[__RATE__])'
  'template|{{device}} - Write|rate(node_disk_written_bytes_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
