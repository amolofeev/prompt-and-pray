#!/usr/bin/env bash
# file-nodes-size.sh — Storage Filesystem / File Nodes Size.
#
# Повторяет панель «File Nodes Size» дашборда Node Exporter Full (rYdddlPWk).
# Всего inodes по ФС.
#
# Единица: short. Серии: {{mountpoint}}.
#
#   file-nodes-size.sh --selector '{job="node",instance="node-exporter:9100"}'
#   file-nodes-size.sh --selector '…' --since 6h --step 5m
#   file-nodes-size.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=file-nodes-size.sh
METRIC="storage-filesystem__file-nodes-size"
UNIT="short"
TITLE="Storage Filesystem / File Nodes Size"

read -r -d '' USAGE <<'EOF' || true
file-nodes-size.sh — Storage Filesystem / File Nodes Size.

Всего inodes по ФС.

Единица: short. Серии: {{mountpoint}}.

Использование:
  file-nodes-size.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  file-nodes-size.sh --selector '…' --since 6h --step 5m
  file-nodes-size.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'device!~'"'"'rootfs'"'"'')"

EXPRS=(
  'template|{{mountpoint}}|node_filesystem_files__SEL1__'
)

collect "${EXPRS[@]}"
render
