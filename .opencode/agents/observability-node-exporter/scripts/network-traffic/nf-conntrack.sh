#!/usr/bin/env bash
# nf-conntrack.sh — Network Traffic / NF Conntrack.
#
# Повторяет панель «NF Conntrack» дашборда Node Exporter Full (rYdddlPWk).
# NF conntrack: занятые записи и лимит.
#
# Единица: short. Серии: NF conntrack entries, NF conntrack limit.
#
#   nf-conntrack.sh --selector '{job="node",instance="node-exporter:9100"}'
#   nf-conntrack.sh --selector '…' --since 6h --step 5m
#   nf-conntrack.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=nf-conntrack.sh
METRIC="network-traffic__nf-conntrack"
UNIT="short"
TITLE="Network Traffic / NF Conntrack"

read -r -d '' USAGE <<'EOF' || true
nf-conntrack.sh — Network Traffic / NF Conntrack.

NF conntrack: занятые записи и лимит.

Единица: short. Серии: NF conntrack entries, NF conntrack limit.

Использование:
  nf-conntrack.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  nf-conntrack.sh --selector '…' --since 6h --step 5m
  nf-conntrack.sh --selector '…' --json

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
  'plain|NF conntrack entries|node_nf_conntrack_entries__SEL__'
  'plain|NF conntrack limit|node_nf_conntrack_entries_limit__SEL__'
)

collect "${EXPRS[@]}"
render
