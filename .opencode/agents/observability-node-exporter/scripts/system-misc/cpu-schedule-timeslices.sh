#!/usr/bin/env bash
# cpu-schedule-timeslices.sh — System Misc / CPU Schedule Timeslices.
#
# Повторяет панель «CPU Schedule Timeslices» дашборда Node Exporter Full (rYdddlPWk).
# Таймслайсы планировщика в секунду по ядрам.
#
# Единица: ops. Серии: CPU {{ cpu }}.
#
#   cpu-schedule-timeslices.sh --selector '{job="node",instance="node-exporter:9100"}'
#   cpu-schedule-timeslices.sh --selector '…' --since 6h --step 5m
#   cpu-schedule-timeslices.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=cpu-schedule-timeslices.sh
METRIC="system-misc__cpu-schedule-timeslices"
UNIT="ops"
TITLE="System Misc / CPU Schedule Timeslices"

read -r -d '' USAGE <<'EOF' || true
cpu-schedule-timeslices.sh — System Misc / CPU Schedule Timeslices.

Таймслайсы планировщика в секунду по ядрам.

Единица: ops. Серии: CPU {{ cpu }}.

Использование:
  cpu-schedule-timeslices.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  cpu-schedule-timeslices.sh --selector '…' --since 6h --step 5m
  cpu-schedule-timeslices.sh --selector '…' --json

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
  'template|CPU {{ cpu }}|rate(node_schedstat_timeslices_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
