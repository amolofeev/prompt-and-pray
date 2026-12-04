#!/usr/bin/env bash
# pressure-stall-information.sh — CPU / Memory / Net / Disk / Pressure Stall Information.
#
# Повторяет панель «Pressure Stall Information» дашборда Node Exporter Full (rYdddlPWk).
# PSI: some/full по CPU, памяти и IO — насколько задачи стоят в ожидании.
#
# Единица: percentunit. Серии: CPU - Some, Memory - Some, Memory - Full, I/O - Some, I/O - Full, IRQ - Full.
#
#   pressure-stall-information.sh --selector '{job="node",instance="node-exporter:9100"}'
#   pressure-stall-information.sh --selector '…' --since 6h --step 5m
#   pressure-stall-information.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=pressure-stall-information.sh
METRIC="cpu-memory-net-disk__pressure-stall-information"
UNIT="percentunit"
TITLE="CPU / Memory / Net / Disk / Pressure Stall Information"

read -r -d '' USAGE <<'EOF' || true
pressure-stall-information.sh — CPU / Memory / Net / Disk / Pressure Stall Information.

PSI: some/full по CPU, памяти и IO — насколько задачи стоят в ожидании.

Единица: percentunit. Серии: CPU - Some, Memory - Some, Memory - Full, I/O - Some, I/O - Full, IRQ - Full.

Использование:
  pressure-stall-information.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  pressure-stall-information.sh --selector '…' --since 6h --step 5m
  pressure-stall-information.sh --selector '…' --json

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
  'plain|CPU - Some|rate(node_pressure_cpu_waiting_seconds_total__SEL__[__RATE__])'
  'plain|Memory - Some|rate(node_pressure_memory_waiting_seconds_total__SEL__[__RATE__])'
  'plain|Memory - Full|rate(node_pressure_memory_stalled_seconds_total__SEL__[__RATE__])'
  'plain|I/O - Some|rate(node_pressure_io_waiting_seconds_total__SEL__[__RATE__])'
  'plain|I/O - Full|rate(node_pressure_io_stalled_seconds_total__SEL__[__RATE__])'
  'plain|IRQ - Full|rate(node_pressure_irq_stalled_seconds_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
