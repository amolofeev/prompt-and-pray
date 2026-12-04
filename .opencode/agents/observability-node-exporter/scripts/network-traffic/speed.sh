#!/usr/bin/env bash
# speed.sh — Network Traffic / Speed.
#
# Повторяет панель «Speed» дашборда Node Exporter Full (rYdddlPWk).
# Максимальная скорость интерфейса в бит/с (паспортная, не текущая).
#
# Единица: bps. Серии: {{ device }}.
#
#   speed.sh --selector '{job="node",instance="node-exporter:9100"}'
#   speed.sh --selector '…' --since 6h --step 5m
#   speed.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=speed.sh
METRIC="network-traffic__speed"
UNIT="bps"
TITLE="Network Traffic / Speed"

read -r -d '' USAGE <<'EOF' || true
speed.sh — Network Traffic / Speed.

Максимальная скорость интерфейса в бит/с (паспортная, не текущая).

Единица: bps. Серии: {{ device }}.

Использование:
  speed.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  speed.sh --selector '…' --since 6h --step 5m
  speed.sh --selector '…' --json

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
  'template|{{ device }}|node_network_speed_bytes__SEL__ * 8'
)

collect "${EXPRS[@]}"
render
