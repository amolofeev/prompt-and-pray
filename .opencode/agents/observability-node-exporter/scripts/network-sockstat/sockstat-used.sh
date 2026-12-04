#!/usr/bin/env bash
# sockstat-used.sh — Network Sockstat / Sockstat Used.
#
# Повторяет панель «Sockstat Used» дашборда Node Exporter Full (rYdddlPWk).
# Всего используемых сокетов всех протоколов.
#
# Единица: short. Серии: Total sockets.
#
#   sockstat-used.sh --selector '{job="node",instance="node-exporter:9100"}'
#   sockstat-used.sh --selector '…' --since 6h --step 5m
#   sockstat-used.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=sockstat-used.sh
METRIC="network-sockstat__sockstat-used"
UNIT="short"
TITLE="Network Sockstat / Sockstat Used"

read -r -d '' USAGE <<'EOF' || true
sockstat-used.sh — Network Sockstat / Sockstat Used.

Всего используемых сокетов всех протоколов.

Единица: short. Серии: Total sockets.

Использование:
  sockstat-used.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  sockstat-used.sh --selector '…' --since 6h --step 5m
  sockstat-used.sh --selector '…' --json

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
  'plain|Total sockets|node_sockstat_sockets_used__SEL__'
)

collect "${EXPRS[@]}"
render
