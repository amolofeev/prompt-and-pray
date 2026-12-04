#!/usr/bin/env bash
# tcp-syncookie.sh — Network Netstat / TCP SynCookie.
#
# Повторяет панель «TCP SynCookie» дашборда Node Exporter Full (rYdddlPWk).
# SYN cookies: отправлено/проверено/провалено (защита от SYN-flood).
#
# Единица: eps. Серии: SYN Cookies Failed, SYN Cookies Validated, SYN Cookies Sent.
#
#   tcp-syncookie.sh --selector '{job="node",instance="node-exporter:9100"}'
#   tcp-syncookie.sh --selector '…' --since 6h --step 5m
#   tcp-syncookie.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=tcp-syncookie.sh
METRIC="network-netstat__tcp-syncookie"
UNIT="eps"
TITLE="Network Netstat / TCP SynCookie"

read -r -d '' USAGE <<'EOF' || true
tcp-syncookie.sh — Network Netstat / TCP SynCookie.

SYN cookies: отправлено/проверено/провалено (защита от SYN-flood).

Единица: eps. Серии: SYN Cookies Failed, SYN Cookies Validated, SYN Cookies Sent.

Использование:
  tcp-syncookie.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  tcp-syncookie.sh --selector '…' --since 6h --step 5m
  tcp-syncookie.sh --selector '…' --json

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
  'plain|SYN Cookies Failed|rate(node_netstat_TcpExt_SyncookiesFailed__SEL__[__RATE__])'
  'plain|SYN Cookies Validated|rate(node_netstat_TcpExt_SyncookiesRecv__SEL__[__RATE__])'
  'plain|SYN Cookies Sent|rate(node_netstat_TcpExt_SyncookiesSent__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
