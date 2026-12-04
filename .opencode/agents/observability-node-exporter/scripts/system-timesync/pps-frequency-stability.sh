#!/usr/bin/env bash
# pps-frequency-stability.sh — System Timesync / PPS Frequency / Stability.
#
# Повторяет панель «PPS Frequency / Stability» дашборда Node Exporter Full (rYdddlPWk).
# PPS: частотное смещение и стабильность (джиттер) в Гц.
#
# Единица: hertz. Серии: PPS Frequency Offset, PPS Frequency Stability.
#
#   pps-frequency-stability.sh --selector '{job="node",instance="node-exporter:9100"}'
#   pps-frequency-stability.sh --selector '…' --since 6h --step 5m
#   pps-frequency-stability.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=pps-frequency-stability.sh
METRIC="system-timesync__pps-frequency-stability"
UNIT="hertz"
TITLE="System Timesync / PPS Frequency / Stability"

read -r -d '' USAGE <<'EOF' || true
pps-frequency-stability.sh — System Timesync / PPS Frequency / Stability.

PPS: частотное смещение и стабильность (джиттер) в Гц.

Единица: hertz. Серии: PPS Frequency Offset, PPS Frequency Stability.

Использование:
  pps-frequency-stability.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  pps-frequency-stability.sh --selector '…' --since 6h --step 5m
  pps-frequency-stability.sh --selector '…' --json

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
  'plain|PPS Frequency Offset|node_timex_pps_frequency_hertz__SEL__'
  'plain|PPS Frequency Stability|node_timex_pps_stability_hertz__SEL__'
)

collect "${EXPRS[@]}"
render
