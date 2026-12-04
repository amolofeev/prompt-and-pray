#!/usr/bin/env bash
# filesystem-in-readonly-error.sh — Storage Filesystem / Filesystem in ReadOnly / Error.
#
# Повторяет панель «Filesystem in ReadOnly / Error» дашборда Node Exporter Full (rYdddlPWk).
# ФС в read-only и ошибки устройства (1 = проблема).
#
# Единица: bool_yes_no. Серии: {{mountpoint}} - ReadOnly, {{mountpoint}} - Device error.
#
#   filesystem-in-readonly-error.sh --selector '{job="node",instance="node-exporter:9100"}'
#   filesystem-in-readonly-error.sh --selector '…' --since 6h --step 5m
#   filesystem-in-readonly-error.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=filesystem-in-readonly-error.sh
METRIC="storage-filesystem__filesystem-in-readonly-error"
UNIT="bool_yes_no"
TITLE="Storage Filesystem / Filesystem in ReadOnly / Error"

read -r -d '' USAGE <<'EOF' || true
filesystem-in-readonly-error.sh — Storage Filesystem / Filesystem in ReadOnly / Error.

ФС в read-only и ошибки устройства (1 = проблема).

Единица: bool_yes_no. Серии: {{mountpoint}} - ReadOnly, {{mountpoint}} - Device error.

Использование:
  filesystem-in-readonly-error.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  filesystem-in-readonly-error.sh --selector '…' --since 6h --step 5m
  filesystem-in-readonly-error.sh --selector '…' --json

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
SEL2="$(sel_with "$SEL" 'device!~'"'"'rootfs'"'"',fstype!~'"'"'tmpfs'"'"'')"

EXPRS=(
  'template|{{mountpoint}} - ReadOnly|node_filesystem_readonly__SEL1__'
  'template|{{mountpoint}} - Device error|node_filesystem_device_error__SEL2__'
)

collect "${EXPRS[@]}"
render
