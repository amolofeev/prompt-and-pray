#!/usr/bin/env bash
# pps-time-accuracy.sh — System Timesync / PPS Time Accuracy.
#
# Повторяет панель «PPS Time Accuracy» дашборда Node Exporter Full (rYdddlPWk).
# PPS: джиттер и сдвиг относительно системных часов.
#
# Единица: s. Серии: PPS Jitter, PPS Shift.
#
#   pps-time-accuracy.sh --selector '{job="node",instance="node-exporter:9100"}'
#   pps-time-accuracy.sh --selector '…' --since 6h --step 5m
#   pps-time-accuracy.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=pps-time-accuracy.sh
METRIC="system-timesync__pps-time-accuracy"
UNIT="s"
TITLE="System Timesync / PPS Time Accuracy"

read -r -d '' USAGE <<'EOF' || true
pps-time-accuracy.sh — System Timesync / PPS Time Accuracy.

PPS: джиттер и сдвиг относительно системных часов.

Единица: s. Серии: PPS Jitter, PPS Shift.

Использование:
  pps-time-accuracy.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  pps-time-accuracy.sh --selector '…' --since 6h --step 5m
  pps-time-accuracy.sh --selector '…' --json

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
  'plain|PPS Jitter|node_timex_pps_jitter_seconds__SEL__'
  'plain|PPS Shift|node_timex_pps_shift_seconds__SEL__'
)

collect "${EXPRS[@]}"
render
