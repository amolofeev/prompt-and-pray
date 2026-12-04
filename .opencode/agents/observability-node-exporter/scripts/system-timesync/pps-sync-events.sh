#!/usr/bin/env bash
# pps-sync-events.sh — System Timesync / PPS Sync Events.
#
# Повторяет панель «PPS Sync Events» дашборда Node Exporter Full (rYdddlPWk).
# PPS: события калибровки, ошибок и превышения стабильности в секунду.
#
# Единица: ops. Серии: PPS Calibrations/sec, PPS Errors/sec, PPS Stability Exceeded/sec, PPS Jitter Events/sec.
#
#   pps-sync-events.sh --selector '{job="node",instance="node-exporter:9100"}'
#   pps-sync-events.sh --selector '…' --since 6h --step 5m
#   pps-sync-events.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=pps-sync-events.sh
METRIC="system-timesync__pps-sync-events"
UNIT="ops"
TITLE="System Timesync / PPS Sync Events"

read -r -d '' USAGE <<'EOF' || true
pps-sync-events.sh — System Timesync / PPS Sync Events.

PPS: события калибровки, ошибок и превышения стабильности в секунду.

Единица: ops. Серии: PPS Calibrations/sec, PPS Errors/sec, PPS Stability Exceeded/sec, PPS Jitter Events/sec.

Использование:
  pps-sync-events.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  pps-sync-events.sh --selector '…' --since 6h --step 5m
  pps-sync-events.sh --selector '…' --json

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
  'plain|PPS Calibrations/sec|rate(node_timex_pps_calibration_total__SEL__[__RATE__])'
  'plain|PPS Errors/sec|rate(node_timex_pps_error_total__SEL__[__RATE__])'
  'plain|PPS Stability Exceeded/sec|rate(node_timex_pps_stability_exceeded_total__SEL__[__RATE__])'
  'plain|PPS Jitter Events/sec|rate(node_timex_pps_jitter_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
