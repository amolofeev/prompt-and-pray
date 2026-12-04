#!/usr/bin/env bash
# tcp-udp-kernel-buffer-memory-pages.sh — Network Sockstat / TCP/UDP Kernel Buffer Memory Pages.
#
# Повторяет панель «TCP/UDP Kernel Buffer Memory Pages» дашборда Node Exporter Full (rYdddlPWk).
# Память TCP/UDP сокетов в страницах.
#
# Единица: short. Серии: TCP, UDP.
#
#   tcp-udp-kernel-buffer-memory-pages.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-udp-kernel-buffer-memory-pages.sh --selector '…' --since 6h --step 5m
#   tcp-udp-kernel-buffer-memory-pages.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-udp-kernel-buffer-memory-pages.sh
METRIC="network-sockstat__tcp-udp-kernel-buffer-memory-pages"
UNIT="short"
TITLE="Network Sockstat / TCP/UDP Kernel Buffer Memory Pages"

read -r -d '' USAGE <<'EOF' || true
tcp-udp-kernel-buffer-memory-pages.sh — Network Sockstat / TCP/UDP Kernel Buffer Memory Pages.

Память TCP/UDP сокетов в страницах.

Единица: short. Серии: TCP, UDP.

Использование:
  tcp-udp-kernel-buffer-memory-pages.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-udp-kernel-buffer-memory-pages.sh --selector '…' --since 6h --step 5m
  tcp-udp-kernel-buffer-memory-pages.sh --selector '…' --json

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
  'plain|TCP|node_sockstat_TCP_mem__SEL__'
  'plain|UDP|node_sockstat_UDP_mem__SEL__'
)

collect "${EXPRS[@]}"
render
