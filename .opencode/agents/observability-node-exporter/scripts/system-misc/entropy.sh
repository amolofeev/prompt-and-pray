#!/usr/bin/env bash
# entropy.sh — System Misc / Entropy.
#
# Повторяет панель «Entropy» дашборда Node Exporter Full (rYdddlPWk).
# Entropy: доступные биты и размер пула.
#
# Единица: decbits. Серии: Entropy available, Entropy pool max.
#
#   entropy.sh --selector '{job="node",instance="node-exporter:9100"}'
#   entropy.sh --selector '…' --since 6h --step 5m
#   entropy.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=entropy.sh
METRIC="system-misc__entropy"
UNIT="decbits"
TITLE="System Misc / Entropy"

read -r -d '' USAGE <<'EOF' || true
entropy.sh — System Misc / Entropy.

Entropy: доступные биты и размер пула.

Единица: decbits. Серии: Entropy available, Entropy pool max.

Использование:
  entropy.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  entropy.sh --selector '…' --since 6h --step 5m
  entropy.sh --selector '…' --json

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
  'plain|Entropy available|node_entropy_available_bits__SEL__'
  'plain|Entropy pool max|node_entropy_pool_size_bits__SEL__'
)

collect "${EXPRS[@]}"
render
