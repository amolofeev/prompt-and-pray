#!/usr/bin/env bash
# systemd-sockets-accepted.sh — Systemd / Systemd Sockets Accepted.
#
# Повторяет панель «Systemd Sockets Accepted» дашборда Node Exporter Full (rYdddlPWk).
# Принятые соединения по systemd-сокетам в секунду.
#
# Единица: eps. Серии: {{ name }}.
#
#   systemd-sockets-accepted.sh --selector '{job="node",instance="node-exporter:9100"}'
#   systemd-sockets-accepted.sh --selector '…' --since 6h --step 5m
#   systemd-sockets-accepted.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=systemd-sockets-accepted.sh
METRIC="systemd__systemd-sockets-accepted"
UNIT="eps"
TITLE="Systemd / Systemd Sockets Accepted"

read -r -d '' USAGE <<'EOF' || true
systemd-sockets-accepted.sh — Systemd / Systemd Sockets Accepted.

Принятые соединения по systemd-сокетам в секунду.

Единица: eps. Серии: {{ name }}.

Использование:
  systemd-sockets-accepted.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  systemd-sockets-accepted.sh --selector '…' --since 6h --step 5m
  systemd-sockets-accepted.sh --selector '…' --json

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
  'template|{{ name }}|rate(node_systemd_socket_accepted_connections_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
