#!/usr/bin/env bash
# cpu-basic.sh — Basic CPU / Mem / Net / Disk / CPU Basic.
#
# Повторяет панель «CPU Basic» дашборда Node Exporter Full (rYdddlPWk).
# CPU busy vs idle по типам активности: system, user, iowait, IRQ, прочее, idle (доли, а не %).
#
# Единица: percentunit. Серии: Busy System, Busy User, Busy Iowait, Busy IRQs, Busy Other, Idle.
#
#   cpu-basic.sh --selector '{job="node",instance="node-exporter:9100"}'
#   cpu-basic.sh --selector '…' --since 6h --step 5m
#   cpu-basic.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=cpu-basic.sh
METRIC="basic__cpu-basic"
UNIT="percentunit"
TITLE="Basic CPU / Mem / Net / Disk / CPU Basic"

read -r -d '' USAGE <<'EOF' || true
cpu-basic.sh — Basic CPU / Mem / Net / Disk / CPU Basic.

CPU busy vs idle по типам активности: system, user, iowait, IRQ, прочее, idle (доли, а не %).

Единица: percentunit. Серии: Busy System, Busy User, Busy Iowait, Busy IRQs, Busy Other, Idle.

Использование:
  cpu-basic.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  cpu-basic.sh --selector '…' --since 6h --step 5m
  cpu-basic.sh --selector '…' --json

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
SEL3="$(sel_with "$SEL" 'mode="iowait"')"
SEL4="$(sel_with "$SEL" 'mode=~".*irq"')"
SEL5="$(sel_with "$SEL" 'mode!='"'"'idle'"'"',mode!='"'"'user'"'"',mode!='"'"'system'"'"',mode!='"'"'iowait'"'"',mode!='"'"'irq'"'"',mode!='"'"'softirq'"'"'')"
SEL6="$(sel_with "$SEL" 'mode="idle"')"

EXPRS=(
  'plain|Busy System|avg by (instance)(rate(node_cpu_seconds_total__SEL1__[__RATE__]))'
  'plain|Busy User|avg by (instance)(rate(node_cpu_seconds_total__SEL2__[__RATE__]))'
  'plain|Busy Iowait|avg by (instance)(rate(node_cpu_seconds_total__SEL3__[__RATE__]))'
  'plain|Busy IRQs|avg by (instance)(sum without(mode) (rate(node_cpu_seconds_total__SEL4__[__RATE__])))'
  'plain|Busy Other|avg by (instance)(sum without (mode) (rate(node_cpu_seconds_total__SEL5__[__RATE__])))'
  'plain|Idle|avg by (instance)(rate(node_cpu_seconds_total__SEL6__[__RATE__]))'
)

collect "${EXPRS[@]}"
render
