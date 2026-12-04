#!/usr/bin/env bash
# systemd-sockets-current.sh — Systemd / Systemd Sockets Current.
#
# Повторяет панель «Systemd Sockets Current» дашборда Node Exporter Full (rYdddlPWk).
# Текущие соединения по systemd-сокетам.
#
# Единица: short. Серии: {{ name }}.
#
#   systemd-sockets-current.sh --selector '{job="node",instance="node-exporter:9100"}'
#   systemd-sockets-current.sh --selector '…' --since 6h --step 5m
#   systemd-sockets-current.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=systemd-sockets-current.sh
METRIC="systemd__systemd-sockets-current"
UNIT="short"
TITLE="Systemd / Systemd Sockets Current"

read -r -d '' USAGE <<'EOF' || true
systemd-sockets-current.sh — Systemd / Systemd Sockets Current.

Текущие соединения по systemd-сокетам.

Единица: short. Серии: {{ name }}.

Использование:
  systemd-sockets-current.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  systemd-sockets-current.sh --selector '…' --since 6h --step 5m
  systemd-sockets-current.sh --selector '…' --json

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
  'template|{{ name }}|node_systemd_socket_current_connections__SEL__'
)

collect "${EXPRS[@]}"
render
