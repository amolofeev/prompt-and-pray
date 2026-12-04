#!/usr/bin/env bash
# node-exporter-scrape-time.sh — Node Exporter / Node Exporter Scrape Time.
#
# Повторяет панель «Node Exporter Scrape Time» дашборда Node Exporter Full (rYdddlPWk).
# Время скрейпа по каждому коллектору node_exporter.
#
# Единица: s. Серии: {{collector}}.
#
#   node-exporter-scrape-time.sh --selector '{job="node",instance="node-exporter:9100"}'
#   node-exporter-scrape-time.sh --selector '…' --since 6h --step 5m
#   node-exporter-scrape-time.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=node-exporter-scrape-time.sh
METRIC="node-exporter__node-exporter-scrape-time"
UNIT="s"
TITLE="Node Exporter / Node Exporter Scrape Time"

read -r -d '' USAGE <<'EOF' || true
node-exporter-scrape-time.sh — Node Exporter / Node Exporter Scrape Time.

Время скрейпа по каждому коллектору node_exporter.

Единица: s. Серии: {{collector}}.

Использование:
  node-exporter-scrape-time.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  node-exporter-scrape-time.sh --selector '…' --since 6h --step 5m
  node-exporter-scrape-time.sh --selector '…' --json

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
  'template|{{collector}}|node_scrape_collector_duration_seconds__SEL__'
)

collect "${EXPRS[@]}"
render
