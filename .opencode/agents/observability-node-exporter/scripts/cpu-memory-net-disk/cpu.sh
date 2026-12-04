#!/usr/bin/env bash
# cpu.sh — CPU / Memory / Net / Disk / CPU.
#
# Повторяет панель «CPU» дашборда Node Exporter Full (rYdddlPWk).
# CPU по режимам (system/user/nice/iowait/irq/softirq/steal/idle), нормировано на число ядер.
#
# Единица: percentunit. Серии: System - Processes executing in kernel mode, User - Normal processes executing in user mode, Nice - Niced processes executing in user mode, Iowait - Waiting for I/O to complete, Irq - Servicing interrupts, Softirq - Servicing softirqs, Steal - Time spent in other operating systems when running in a virtualized environment, Idle - Waiting for something to happen, Guest CPU usage.
#
#   cpu.sh --selector '{job="node",instance="node-exporter:9100"}'
#   cpu.sh --selector '…' --since 6h --step 5m
#   cpu.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=cpu.sh
METRIC="cpu-memory-net-disk__cpu"
UNIT="percentunit"
TITLE="CPU / Memory / Net / Disk / CPU"

read -r -d '' USAGE <<'EOF' || true
cpu.sh — CPU / Memory / Net / Disk / CPU.

CPU по режимам (system/user/nice/iowait/irq/softirq/steal/idle), нормировано на число ядер.

Единица: percentunit. Серии: System - Processes executing in kernel mode, User - Normal processes executing in user mode, Nice - Niced processes executing in user mode, Iowait - Waiting for I/O to complete, Irq - Servicing interrupts, Softirq - Servicing softirqs, Steal - Time spent in other operating systems when running in a virtualized environment, Idle - Waiting for something to happen, Guest CPU usage.

Использование:
  cpu.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  cpu.sh --selector '…' --since 6h --step 5m
  cpu.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'mode="system"')"
SEL2="$(sel_with "$SEL" 'mode="user"')"
SEL3="$(sel_with "$SEL" 'mode="nice"')"
SEL4="$(sel_with "$SEL" 'mode="iowait"')"
SEL5="$(sel_with "$SEL" 'mode="irq"')"
SEL6="$(sel_with "$SEL" 'mode="softirq"')"
SEL7="$(sel_with "$SEL" 'mode="steal"')"
SEL8="$(sel_with "$SEL" 'mode="idle"')"

EXPRS=(
  'plain|System - Processes executing in kernel mode|sum by (instance)(rate(node_cpu_seconds_total__SEL1__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|User - Normal processes executing in user mode|sum by (instance)(rate(node_cpu_seconds_total__SEL2__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Nice - Niced processes executing in user mode|sum by (instance)(rate(node_cpu_seconds_total__SEL3__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Iowait - Waiting for I/O to complete|sum by (instance)(rate(node_cpu_seconds_total__SEL4__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Irq - Servicing interrupts|sum by (instance)(rate(node_cpu_seconds_total__SEL5__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Softirq - Servicing softirqs|sum by (instance)(rate(node_cpu_seconds_total__SEL6__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Steal - Time spent in other operating systems when running in a virtualized environment|sum by (instance)(rate(node_cpu_seconds_total__SEL7__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Idle - Waiting for something to happen|sum by (instance)(rate(node_cpu_seconds_total__SEL8__[__RATE__])) / scalar(count(count(node_cpu_seconds_total__SEL__) by (cpu)))'
  'plain|Guest CPU usage|sum by(instance) (rate(node_cpu_guest_seconds_total__SEL__[__RATE__])) / on(instance) group_left sum by (instance)((rate(node_cpu_seconds_total__SEL__[__RATE__]))) > 0'
)

collect "${EXPRS[@]}"
render
