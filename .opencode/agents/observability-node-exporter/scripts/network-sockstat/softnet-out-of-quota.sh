#!/usr/bin/env bash
# softnet-out-of-quota.sh — Network Sockstat / Softnet Out of Quota.
#
# Повторяет панель «Softnet Out of Quota» дашборда Node Exporter Full (rYdddlPWk).
# Softnet: сколько раз не успели разобрать очередь (times squeezed).
#
# Единица: eps. Серии: CPU {{cpu}} - Times Squeezed.
#
#   softnet-out-of-quota.sh --selector '{job="node",instance="node-exporter:9100"}'
#   softnet-out-of-quota.sh --selector '…' --since 6h --step 5m
#   softnet-out-of-quota.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=softnet-out-of-quota.sh
METRIC="network-sockstat__softnet-out-of-quota"
UNIT="eps"
TITLE="Network Sockstat / Softnet Out of Quota"

read -r -d '' USAGE <<'EOF' || true
softnet-out-of-quota.sh — Network Sockstat / Softnet Out of Quota.

Softnet: сколько раз не успели разобрать очередь (times squeezed).

Единица: eps. Серии: CPU {{cpu}} - Times Squeezed.

Использование:
  softnet-out-of-quota.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  softnet-out-of-quota.sh --selector '…' --since 6h --step 5m
  softnet-out-of-quota.sh --selector '…' --json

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
  'template|CPU {{cpu}} - Times Squeezed|rate(node_softnet_times_squeezed_total__SEL__[__RATE__])'
)

collect "${EXPRS[@]}"
render
