#!/usr/bin/env bash
# exporter-file-descriptor-usage.sh — Node Exporter / Exporter File Descriptor Usage.
#
# Повторяет панель «Exporter File Descriptor Usage» дашборда Node Exporter Full (rYdddlPWk).
# File descriptors процесса экспортёра: занятые и лимит.
#
# Единица: short. Серии: Maximum open file descriptors, Open file descriptors.
#
#   exporter-file-descriptor-usage.sh --selector '{job="node",instance="node-exporter:9100"}'
#   exporter-file-descriptor-usage.sh --selector '…' --since 6h --step 5m
#   exporter-file-descriptor-usage.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=exporter-file-descriptor-usage.sh
METRIC="node-exporter__exporter-file-descriptor-usage"
UNIT="short"
TITLE="Node Exporter / Exporter File Descriptor Usage"

read -r -d '' USAGE <<'EOF' || true
exporter-file-descriptor-usage.sh — Node Exporter / Exporter File Descriptor Usage.

File descriptors процесса экспортёра: занятые и лимит.

Единица: short. Серии: Maximum open file descriptors, Open file descriptors.

Использование:
  exporter-file-descriptor-usage.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  exporter-file-descriptor-usage.sh --selector '…' --since 6h --step 5m
  exporter-file-descriptor-usage.sh --selector '…' --json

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
  'plain|Maximum open file descriptors|process_max_fds__SEL__'
  'plain|Open file descriptors|process_open_fds__SEL__'
)

collect "${EXPRS[@]}"
render
