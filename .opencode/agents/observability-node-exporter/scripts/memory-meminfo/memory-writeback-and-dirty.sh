#!/usr/bin/env bash
# memory-writeback-and-dirty.sh — Memory Meminfo / Memory Writeback and Dirty.
#
# Повторяет панель «Memory Writeback and Dirty» дашборда Node Exporter Full (rYdddlPWk).
# Dirty/Writeback память: изменённые страницы, ждущие и идущие на диск.
#
# Единица: bytes. Серии: Writeback – Memory currently being flushed to disk, WritebackTmp – FUSE temporary writeback buffers, Dirty – Memory marked dirty (pending write to disk), NFS Unstable – Pages sent to NFS server, awaiting storage commit.
#
#   memory-writeback-and-dirty.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-writeback-and-dirty.sh --selector '…' --since 6h --step 5m
#   memory-writeback-and-dirty.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-writeback-and-dirty.sh
METRIC="memory-meminfo__memory-writeback-and-dirty"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Writeback and Dirty"

read -r -d '' USAGE <<'EOF' || true
memory-writeback-and-dirty.sh — Memory Meminfo / Memory Writeback and Dirty.

Dirty/Writeback память: изменённые страницы, ждущие и идущие на диск.

Единица: bytes. Серии: Writeback – Memory currently being flushed to disk, WritebackTmp – FUSE temporary writeback buffers, Dirty – Memory marked dirty (pending write to disk), NFS Unstable – Pages sent to NFS server, awaiting storage commit.

Использование:
  memory-writeback-and-dirty.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-writeback-and-dirty.sh --selector '…' --since 6h --step 5m
  memory-writeback-and-dirty.sh --selector '…' --json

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
  'plain|Writeback – Memory currently being flushed to disk|node_memory_Writeback_bytes__SEL__'
  'plain|WritebackTmp – FUSE temporary writeback buffers|node_memory_WritebackTmp_bytes__SEL__'
  'plain|Dirty – Memory marked dirty (pending write to disk)|node_memory_Dirty_bytes__SEL__'
  'plain|NFS Unstable – Pages sent to NFS server, awaiting storage commit|node_memory_NFS_Unstable_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
