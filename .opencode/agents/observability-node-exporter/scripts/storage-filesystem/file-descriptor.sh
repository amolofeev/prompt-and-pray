#!/usr/bin/env bash
# file-descriptor.sh — Storage Filesystem / File Descriptor.
#
# Повторяет панель «File Descriptor» дашборда Node Exporter Full (rYdddlPWk).
# File descriptors: занятые против максимального лимита.
#
# Единица: short. Серии: Max open files, Open files.
#
#   file-descriptor.sh --selector '{job="node",instance="node-exporter:9100"}'
#   file-descriptor.sh --selector '…' --since 6h --step 5m
#   file-descriptor.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=file-descriptor.sh
METRIC="storage-filesystem__file-descriptor"
UNIT="short"
TITLE="Storage Filesystem / File Descriptor"

read -r -d '' USAGE <<'EOF' || true
file-descriptor.sh — Storage Filesystem / File Descriptor.

File descriptors: занятые против максимального лимита.

Единица: short. Серии: Max open files, Open files.

Использование:
  file-descriptor.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  file-descriptor.sh --selector '…' --since 6h --step 5m
  file-descriptor.sh --selector '…' --json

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
  'plain|Max open files|node_filefd_maximum__SEL__'
  'plain|Open files|node_filefd_allocated__SEL__'
)

collect "${EXPRS[@]}"
render
