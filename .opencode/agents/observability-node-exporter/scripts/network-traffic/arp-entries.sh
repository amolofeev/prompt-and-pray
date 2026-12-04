#!/usr/bin/env bash
# arp-entries.sh — Network Traffic / ARP Entries.
#
# Повторяет панель «ARP Entries» дашборда Node Exporter Full (rYdddlPWk).
# Число ARP-записей по интерфейсам.
#
# Единица: short. Серии: {{ device }} ARP Table.
#
#   arp-entries.sh --selector '{job="node",instance="node-exporter:9100"}'
#   arp-entries.sh --selector '…' --since 6h --step 5m
#   arp-entries.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=arp-entries.sh
METRIC="network-traffic__arp-entries"
UNIT="short"
TITLE="Network Traffic / ARP Entries"

read -r -d '' USAGE <<'EOF' || true
arp-entries.sh — Network Traffic / ARP Entries.

Число ARP-записей по интерфейсам.

Единица: short. Серии: {{ device }} ARP Table.

Использование:
  arp-entries.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  arp-entries.sh --selector '…' --since 6h --step 5m
  arp-entries.sh --selector '…' --json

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
  'template|{{ device }} ARP Table|node_arp_entries__SEL__'
)

collect "${EXPRS[@]}"
render
