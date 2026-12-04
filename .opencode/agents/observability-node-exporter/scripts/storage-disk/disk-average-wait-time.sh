#!/usr/bin/env bash
# disk-average-wait-time.sh — Storage Disk / Disk Average Wait Time.
#
# Повторяет панель «Disk Average Wait Time» дашборда Node Exporter Full (rYdddlPWk).
# Среднее время обслуживания запроса диском (очередь + сервис), с.
#
# Единица: s. Серии: {{device}} - Read, {{device}} - Write.
#
#   disk-average-wait-time.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-average-wait-time.sh --selector '…' --since 6h --step 5m
#   disk-average-wait-time.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-average-wait-time.sh
METRIC="storage-disk__disk-average-wait-time"
UNIT="s"
TITLE="Storage Disk / Disk Average Wait Time"

read -r -d '' USAGE <<'EOF' || true
disk-average-wait-time.sh — Storage Disk / Disk Average Wait Time.

Среднее время обслуживания запроса диском (очередь + сервис), с.

Единица: s. Серии: {{device}} - Read, {{device}} - Write.

Использование:
  disk-average-wait-time.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-average-wait-time.sh --selector '…' --since 6h --step 5m
  disk-average-wait-time.sh --selector '…' --json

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
  'template|{{device}} - Read|(rate(node_disk_reads_completed_total__SEL__[__RATE__]) > bool 0) * (rate(node_disk_read_time_seconds_total__SEL__[__RATE__]) / rate(node_disk_reads_completed_total__SEL__[__RATE__]))'
  'template|{{device}} - Write|(rate(node_disk_writes_completed_total__SEL__[__RATE__]) > bool 0) * (rate(node_disk_write_time_seconds_total__SEL__[__RATE__]) / rate(node_disk_writes_completed_total__SEL__[__RATE__]))'
)

collect "${EXPRS[@]}"
render
