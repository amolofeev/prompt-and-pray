#!/usr/bin/env bash
# memory-anonymous.sh — Memory Meminfo / Memory Anonymous.
#
# Повторяет панель «Memory Anonymous» дашборда Node Exporter Full (rYdddlPWk).
# Анонимная память: AnonPages и AnonHugePages.
#
# Единица: bytes. Серии: AnonHugePages – Anonymous memory using HugePages, AnonPages – Anonymous memory (non-file-backed).
#
#   memory-anonymous.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-anonymous.sh --selector '…' --since 6h --step 5m
#   memory-anonymous.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-anonymous.sh
METRIC="memory-meminfo__memory-anonymous"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Anonymous"

read -r -d '' USAGE <<'EOF' || true
memory-anonymous.sh — Memory Meminfo / Memory Anonymous.

Анонимная память: AnonPages и AnonHugePages.

Единица: bytes. Серии: AnonHugePages – Anonymous memory using HugePages, AnonPages – Anonymous memory (non-file-backed).

Использование:
  memory-anonymous.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-anonymous.sh --selector '…' --since 6h --step 5m
  memory-anonymous.sh --selector '…' --json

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
  'plain|AnonHugePages – Anonymous memory using HugePages|node_memory_AnonHugePages_bytes__SEL__'
  'plain|AnonPages – Anonymous memory (non-file-backed)|node_memory_AnonPages_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
