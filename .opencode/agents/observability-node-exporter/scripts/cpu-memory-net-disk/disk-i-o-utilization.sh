#!/usr/bin/env bash
# disk-i-o-utilization.sh — CPU / Memory / Net / Disk / Disk I/O Utilization.
#
# Повторяет панель «Disk I/O Utilization» дашборда Node Exporter Full (rYdddlPWk).
# Занятость диска: доля времени, когда устройство активно обслуживало IO.
#
# Единица: percentunit. Серии: {{device}}.
#
#   disk-i-o-utilization.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-i-o-utilization.sh --selector '…' --since 6h --step 5m
#   disk-i-o-utilization.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-i-o-utilization.sh
METRIC="cpu-memory-net-disk__disk-i-o-utilization"
UNIT="percentunit"
TITLE="CPU / Memory / Net / Disk / Disk I/O Utilization"

read -r -d '' USAGE <<'EOF' || true
disk-i-o-utilization.sh — CPU / Memory / Net / Disk / Disk I/O Utilization.

Занятость диска: доля времени, когда устройство активно обслуживало IO.

Единица: percentunit. Серии: {{device}}.

Использование:
  disk-i-o-utilization.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-i-o-utilization.sh --selector '…' --since 6h --step 5m
  disk-i-o-utilization.sh --selector '…' --json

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
  'template|{{device}}|rate(node_disk_io_time_seconds_total__SEL1__ [__RATE__])'
)

collect "${EXPRS[@]}"
render
