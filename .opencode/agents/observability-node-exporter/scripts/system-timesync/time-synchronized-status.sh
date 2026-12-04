#!/usr/bin/env bash
# time-synchronized-status.sh — System Timesync / Time Synchronized Status.
#
# Повторяет панель «Time Synchronized Status» дашборда Node Exporter Full (rYdddlPWk).
# Статус синхронизации времени (1 = ок) и коэффициент частотной подстройки.
#
# Единица: short. Серии: Sync status (1 = ok), Frequency Adjustment.
#
#   time-synchronized-status.sh --selector '{job="node",instance="node-exporter:9100"}'
#   time-synchronized-status.sh --selector '…' --since 6h --step 5m
#   time-synchronized-status.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=time-synchronized-status.sh
METRIC="system-timesync__time-synchronized-status"
UNIT="short"
TITLE="System Timesync / Time Synchronized Status"

read -r -d '' USAGE <<'EOF' || true
time-synchronized-status.sh — System Timesync / Time Synchronized Status.

Статус синхронизации времени (1 = ок) и коэффициент частотной подстройки.

Единица: short. Серии: Sync status (1 = ok), Frequency Adjustment.

Использование:
  time-synchronized-status.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  time-synchronized-status.sh --selector '…' --since 6h --step 5m
  time-synchronized-status.sh --selector '…' --json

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
  'plain|Sync status (1 = ok)|node_timex_sync_status__SEL__'
  'plain|Frequency Adjustment|node_timex_frequency_adjustment_ratio__SEL__'
)

collect "${EXPRS[@]}"
render
