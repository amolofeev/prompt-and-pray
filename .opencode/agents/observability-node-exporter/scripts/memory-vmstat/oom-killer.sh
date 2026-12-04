#!/usr/bin/env bash
# oom-killer.sh — Memory Vmstat / OOM Killer.
#
# Повторяет панель «OOM Killer» дашборда Node Exporter Full (rYdddlPWk).
# OOM-killer: скорость убийств процессов из-за нехватки памяти (норма 0).
#
# Единица: ops. Серии: OOM Kills.
#
#   oom-killer.sh --selector '{job="node",instance="node-exporter:9100"}'
#   oom-killer.sh --selector '…' --since 6h --step 5m
#   oom-killer.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=oom-killer.sh
METRIC="memory-vmstat__oom-killer"
UNIT="ops"
TITLE="Memory Vmstat / OOM Killer"

read -r -d '' USAGE <<'EOF' || true
oom-killer.sh — Memory Vmstat / OOM Killer.

OOM-killer: скорость убийств процессов из-за нехватки памяти (норма 0).

Единица: ops. Серии: OOM Kills.

Использование:
  oom-killer.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  oom-killer.sh --selector '…' --since 6h --step 5m
  oom-killer.sh --selector '…' --json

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
  'plain|OOM Kills|rate(node_vmstat_oom_kill__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
