#!/usr/bin/env bash
# exporter-process-cpu-usage.sh — Node Exporter / Exporter Process CPU Usage.
#
# Повторяет панель «Exporter Process CPU Usage» дашборда Node Exporter Full (rYdddlPWk).
# CPU, потребляемый процессом node_exporter (user+system).
#
# Единица: percentunit. Серии: Process CPU Usage.
#
#   exporter-process-cpu-usage.sh --selector '{job="node",instance="node-exporter:9100"}'
#   exporter-process-cpu-usage.sh --selector '…' --since 6h --step 5m
#   exporter-process-cpu-usage.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=exporter-process-cpu-usage.sh
METRIC="node-exporter__exporter-process-cpu-usage"
UNIT="percentunit"
TITLE="Node Exporter / Exporter Process CPU Usage"

read -r -d '' USAGE <<'EOF' || true
exporter-process-cpu-usage.sh — Node Exporter / Exporter Process CPU Usage.

CPU, потребляемый процессом node_exporter (user+system).

Единица: percentunit. Серии: Process CPU Usage.

Использование:
  exporter-process-cpu-usage.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  exporter-process-cpu-usage.sh --selector '…' --since 6h --step 5m
  exporter-process-cpu-usage.sh --selector '…' --json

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
  'plain|Process CPU Usage|rate(process_cpu_seconds_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
