#!/usr/bin/env bash
# filesystem-used.sh — CPU / Memory / Net / Disk / Filesystem Used.
#
# Повторяет панель «Filesystem Used» дашборда Node Exporter Full (rYdddlPWk).
# Занятое место на ФС в байтах (size − avail) по mountpoint.
#
# Единица: bytes. Серии: {{mountpoint}}.
#
#   filesystem-used.sh --selector '{job="node",instance="node-exporter:9100"}'
#   filesystem-used.sh --selector '…' --since 6h --step 5m
#   filesystem-used.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=filesystem-used.sh
METRIC="cpu-memory-net-disk__filesystem-used"
UNIT="bytes"
TITLE="CPU / Memory / Net / Disk / Filesystem Used"

read -r -d '' USAGE <<'EOF' || true
filesystem-used.sh — CPU / Memory / Net / Disk / Filesystem Used.

Занятое место на ФС в байтах (size − avail) по mountpoint.

Единица: bytes. Серии: {{mountpoint}}.

Использование:
  filesystem-used.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  filesystem-used.sh --selector '…' --since 6h --step 5m
  filesystem-used.sh --selector '…' --json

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
  'template|{{mountpoint}}|node_filesystem_size_bytes__SEL1__ - node_filesystem_avail_bytes__SEL1__'
)

collect "${EXPRS[@]}"
render
