#!/usr/bin/env bash
# systemd-units-state.sh — Systemd / Systemd Units State.
#
# Повторяет панель «Systemd Units State» дашборда Node Exporter Full (rYdddlPWk).
# Число systemd-юнитов по состояниям (active/failed/…).
#
# Единица: short. Серии: Activating, Active, Deactivating, Failed, Inactive.
#
#   systemd-units-state.sh --selector '{job="node",instance="node-exporter:9100"}'
#   systemd-units-state.sh --selector '…' --since 6h --step 5m
#   systemd-units-state.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=systemd-units-state.sh
METRIC="systemd__systemd-units-state"
UNIT="short"
TITLE="Systemd / Systemd Units State"

read -r -d '' USAGE <<'EOF' || true
systemd-units-state.sh — Systemd / Systemd Units State.

Число systemd-юнитов по состояниям (active/failed/…).

Единица: short. Серии: Activating, Active, Deactivating, Failed, Inactive.

Использование:
  systemd-units-state.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  systemd-units-state.sh --selector '…' --since 6h --step 5m
  systemd-units-state.sh --selector '…' --json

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

SEL1="$(sel_with "$SEL" 'state="activating"')"
SEL2="$(sel_with "$SEL" 'state="active"')"
SEL3="$(sel_with "$SEL" 'state="deactivating"')"
SEL4="$(sel_with "$SEL" 'state="failed"')"
SEL5="$(sel_with "$SEL" 'state="inactive"')"

EXPRS=(
  'plain|Activating|node_systemd_units__SEL1__'
  'plain|Active|node_systemd_units__SEL2__'
  'plain|Deactivating|node_systemd_units__SEL3__'
  'plain|Failed|node_systemd_units__SEL4__'
  'plain|Inactive|node_systemd_units__SEL5__'
)

collect "${EXPRS[@]}"
render
