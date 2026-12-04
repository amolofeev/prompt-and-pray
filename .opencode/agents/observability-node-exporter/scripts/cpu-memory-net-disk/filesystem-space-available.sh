#!/usr/bin/env bash
# filesystem-space-available.sh — CPU / Memory / Net / Disk / Filesystem Space Available.
#
# Повторяет панель «Filesystem Space Available» дашборда Node Exporter Full (rYdddlPWk).
# Свободное место на ФС в байтах по mountpoint.
#
# Единица: bytes. Серии: {{mountpoint}}.
#
#   filesystem-space-available.sh --selector '{job="node",instance="node-exporter:9100"}'
#   filesystem-space-available.sh --selector '…' --since 6h --step 5m
#   filesystem-space-available.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=filesystem-space-available.sh
METRIC="cpu-memory-net-disk__filesystem-space-available"
UNIT="bytes"
TITLE="CPU / Memory / Net / Disk / Filesystem Space Available"

read -r -d '' USAGE <<'EOF' || true
filesystem-space-available.sh — CPU / Memory / Net / Disk / Filesystem Space Available.

Свободное место на ФС в байтах по mountpoint.

Единица: bytes. Серии: {{mountpoint}}.

Использование:
  filesystem-space-available.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  filesystem-space-available.sh --selector '…' --since 6h --step 5m
  filesystem-space-available.sh --selector '…' --json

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
  'template|{{mountpoint}}|node_filesystem_avail_bytes__SEL1__'
)

collect "${EXPRS[@]}"
render
