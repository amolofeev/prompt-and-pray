#!/usr/bin/env bash
# context-switches-interrupts.sh — System Misc / Context Switches / Interrupts.
#
# Повторяет панель «Context Switches / Interrupts» дашборда Node Exporter Full (rYdddlPWk).
# Context switches и аппаратные прерывания в секунду.
#
# Единица: ops. Серии: Context switches, Interrupts.
#
#   context-switches-interrupts.sh --selector '{job="node",instance="node-exporter:9100"}'
#   context-switches-interrupts.sh --selector '…' --since 6h --step 5m
#   context-switches-interrupts.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=context-switches-interrupts.sh
METRIC="system-misc__context-switches-interrupts"
UNIT="ops"
TITLE="System Misc / Context Switches / Interrupts"

read -r -d '' USAGE <<'EOF' || true
context-switches-interrupts.sh — System Misc / Context Switches / Interrupts.

Context switches и аппаратные прерывания в секунду.

Единица: ops. Серии: Context switches, Interrupts.

Использование:
  context-switches-interrupts.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  context-switches-interrupts.sh --selector '…' --since 6h --step 5m
  context-switches-interrupts.sh --selector '…' --json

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
  'plain|Context switches|rate(node_context_switches_total__SEL__[__RATE__])'
  'plain|Interrupts|rate(node_intr_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
