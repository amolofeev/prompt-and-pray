#!/usr/bin/env bash
# irq-detail.sh — System Misc / IRQ Detail.
#
# Повторяет панель «IRQ Detail» дашборда Node Exporter Full (rYdddlPWk).
# Детализация IRQ по типу и устройству; нужен collector.interrupts.
#
# Единица: ops. Серии: {{ type }} - {{ info }}.
#
#   irq-detail.sh --selector '{job="node",instance="node-exporter:9100"}'
#   irq-detail.sh --selector '…' --since 6h --step 5m
#   irq-detail.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=irq-detail.sh
METRIC="system-misc__irq-detail"
UNIT="ops"
TITLE="System Misc / IRQ Detail"

read -r -d '' USAGE <<'EOF' || true
irq-detail.sh — System Misc / IRQ Detail.

Детализация IRQ по типу и устройству; нужен collector.interrupts.

Единица: ops. Серии: {{ type }} - {{ info }}.

Использование:
  irq-detail.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  irq-detail.sh --selector '…' --since 6h --step 5m
  irq-detail.sh --selector '…' --json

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
  'template|{{ type }} - {{ info }}|rate(node_interrupts_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
