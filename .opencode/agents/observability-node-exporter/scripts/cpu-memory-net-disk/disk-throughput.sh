#!/usr/bin/env bash
# disk-throughput.sh — CPU / Memory / Net / Disk / Disk Throughput.
#
# Повторяет панель «Disk Throughput» дашборда Node Exporter Full (rYdddlPWk).
# Throughput диска: байты чтения/записи в секунду по устройствам.
#
# Единица: Bps. Серии: {{device}} - Read, {{device}} - Write.
#
#   disk-throughput.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-throughput.sh --selector '…' --since 6h --step 5m
#   disk-throughput.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-throughput.sh
METRIC="cpu-memory-net-disk__disk-throughput"
UNIT="Bps"
TITLE="CPU / Memory / Net / Disk / Disk Throughput"

read -r -d '' USAGE <<'EOF' || true
disk-throughput.sh — CPU / Memory / Net / Disk / Disk Throughput.

Throughput диска: байты чтения/записи в секунду по устройствам.

Единица: Bps. Серии: {{device}} - Read, {{device}} - Write.

Использование:
  disk-throughput.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-throughput.sh --selector '…' --since 6h --step 5m
  disk-throughput.sh --selector '…' --json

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
  'template|{{device}} - Read|rate(node_disk_read_bytes_total__SEL1__[__RATE__])'
  'template|{{device}} - Write|rate(node_disk_written_bytes_total__SEL1__[__RATE__])'
)

collect "${EXPRS[@]}"
render
