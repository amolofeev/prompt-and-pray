#!/usr/bin/env bash
# sockstat-frag-raw.sh — Network Sockstat / Sockstat FRAG / RAW.
#
# Повторяет панель «Sockstat FRAG / RAW» дашборда Node Exporter Full (rYdddlPWk).
# FRAG и RAW сокеты in-use.
#
# Единица: short. Серии: FRAG - In-Use Sockets, RAW - In-Use Sockets.
#
#   sockstat-frag-raw.sh --selector '{job="node",instance="node-exporter:9100"}'
#   sockstat-frag-raw.sh --selector '…' --since 6h --step 5m
#   sockstat-frag-raw.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=sockstat-frag-raw.sh
METRIC="network-sockstat__sockstat-frag-raw"
UNIT="short"
TITLE="Network Sockstat / Sockstat FRAG / RAW"

read -r -d '' USAGE <<'EOF' || true
sockstat-frag-raw.sh — Network Sockstat / Sockstat FRAG / RAW.

FRAG и RAW сокеты in-use.

Единица: short. Серии: FRAG - In-Use Sockets, RAW - In-Use Sockets.

Использование:
  sockstat-frag-raw.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  sockstat-frag-raw.sh --selector '…' --since 6h --step 5m
  sockstat-frag-raw.sh --selector '…' --json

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
  'plain|FRAG - In-Use Sockets|node_sockstat_FRAG_inuse__SEL__'
  'plain|RAW - In-Use Sockets|node_sockstat_RAW_inuse__SEL__'
)

collect "${EXPRS[@]}"
render
