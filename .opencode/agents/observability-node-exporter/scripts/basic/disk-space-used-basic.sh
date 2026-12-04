#!/usr/bin/env bash
# disk-space-used-basic.sh — Basic CPU / Mem / Net / Disk / Disk Space Used Basic.
#
# Повторяет панель «Disk Space Used Basic» дашборда Node Exporter Full (rYdddlPWk).
# Заполнение каждой ФС в % по mountpoint.
#
# Единица: percent. Серии: {{mountpoint}}.
#
#   disk-space-used-basic.sh --selector '{job="node",instance="node-exporter:9100"}'
#   disk-space-used-basic.sh --selector '…' --since 6h --step 5m
#   disk-space-used-basic.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=disk-space-used-basic.sh
METRIC="basic__disk-space-used-basic"
UNIT="percent"
TITLE="Basic CPU / Mem / Net / Disk / Disk Space Used Basic"

read -r -d '' USAGE <<'EOF' || true
disk-space-used-basic.sh — Basic CPU / Mem / Net / Disk / Disk Space Used Basic.

Заполнение каждой ФС в % по mountpoint.

Единица: percent. Серии: {{mountpoint}}.

Использование:
  disk-space-used-basic.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  disk-space-used-basic.sh --selector '…' --since 6h --step 5m
  disk-space-used-basic.sh --selector '…' --json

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
  'template|{{mountpoint}}|((node_filesystem_size_bytes__SEL1__ - node_filesystem_avail_bytes__SEL1__) / node_filesystem_size_bytes__SEL1__) * 100'
)

collect "${EXPRS[@]}"
render
