#!/usr/bin/env bash
# node-exporter-scrape.sh — Node Exporter / Node Exporter Scrape.
#
# Повторяет панель «Node Exporter Scrape» дашборда Node Exporter Full (rYdddlPWk).
# Успешность коллекторов node_exporter (1 = ок) и textfile-ошибка.
#
# Единица: bool. Серии: {{collector}}, textfile.
#
#   node-exporter-scrape.sh --selector '{job="node",instance="node-exporter:9100"}'
#   node-exporter-scrape.sh --selector '…' --since 6h --step 5m
#   node-exporter-scrape.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=node-exporter-scrape.sh
METRIC="node-exporter__node-exporter-scrape"
UNIT="bool"
TITLE="Node Exporter / Node Exporter Scrape"

read -r -d '' USAGE <<'EOF' || true
node-exporter-scrape.sh — Node Exporter / Node Exporter Scrape.

Успешность коллекторов node_exporter (1 = ок) и textfile-ошибка.

Единица: bool. Серии: {{collector}}, textfile.

Использование:
  node-exporter-scrape.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  node-exporter-scrape.sh --selector '…' --since 6h --step 5m
  node-exporter-scrape.sh --selector '…' --json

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
  'template|{{collector}}|node_scrape_collector_success__SEL__'
  'plain|textfile|1 - node_textfile_scrape_error__SEL__'
)

collect "${EXPRS[@]}"
render
