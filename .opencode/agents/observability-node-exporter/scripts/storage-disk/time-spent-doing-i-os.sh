#!/usr/bin/env bash
# time-spent-doing-i-os.sh — Storage Disk / Time Spent Doing I/Os.
#
# Повторяет панель «Time Spent Doing I/Os» дашборда Node Exporter Full (rYdddlPWk).
# Время, которое диск тратил на IO: general, discard/TRIM, flush кеша.
#
# Единица: percentunit. Серии: {{device}} - General IO, {{device}} - Discard/TRIM, {{device}} - Flush (write cache).
#
#   time-spent-doing-i-os.sh --selector '{job="node",instance="node-exporter:9100"}'
#   time-spent-doing-i-os.sh --selector '…' --since 6h --step 5m
#   time-spent-doing-i-os.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=time-spent-doing-i-os.sh
METRIC="storage-disk__time-spent-doing-i-os"
UNIT="percentunit"
TITLE="Storage Disk / Time Spent Doing I/Os"

read -r -d '' USAGE <<'EOF' || true
time-spent-doing-i-os.sh — Storage Disk / Time Spent Doing I/Os.

Время, которое диск тратил на IO: general, discard/TRIM, flush кеша.

Единица: percentunit. Серии: {{device}} - General IO, {{device}} - Discard/TRIM, {{device}} - Flush (write cache).

Использование:
  time-spent-doing-i-os.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  time-spent-doing-i-os.sh --selector '…' --since 6h --step 5m
  time-spent-doing-i-os.sh --selector '…' --json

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
  'template|{{device}} - General IO|rate(node_disk_io_time_seconds_total__SEL__[__RATE__])'
  'template|{{device}} - Discard/TRIM|rate(node_disk_discard_time_seconds_total__SEL__[__RATE__])'
  'template|{{device}} - Flush (write cache)|rate(node_disk_flush_requests_time_seconds_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
