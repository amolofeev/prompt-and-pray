#!/usr/bin/env bash
# disk-iops.sh — CPU / Memory / Net / Disk / Disk IOps.
#
# Повторяет панель «Disk IOps» дашборда Node Exporter Full (rYdddlPWk).
# IOPS диска: завершённые чтения/записи в секунду по устройствам.
#
# Единица: iops. Серии: {{device}} - Read, {{device}} - Write.
#
#   disk-iops.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-iops.sh --selector '…' --since 6h --step 5m
#   disk-iops.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-iops.sh
METRIC="cpu-memory-net-disk__disk-iops"
UNIT="iops"
TITLE="CPU / Memory / Net / Disk / Disk IOps"

read -r -d '' USAGE <<'EOF' || true
disk-iops.sh — CPU / Memory / Net / Disk / Disk IOps.

IOPS диска: завершённые чтения/записи в секунду по устройствам.

Единица: iops. Серии: {{device}} - Read, {{device}} - Write.

Использование:
  disk-iops.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-iops.sh --selector '…' --since 6h --step 5m
  disk-iops.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'device=~"[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+"')"

EXPRS=(
  'template|{{device}} - Read|rate(node_disk_reads_completed_total__SEL1__[__RATE__])'
  'template|{{device}} - Write|rate(node_disk_writes_completed_total__SEL1__[__RATE__])'
)

collect "${EXPRS[@]}"
render
