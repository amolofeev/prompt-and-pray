#!/usr/bin/env bash
# memory-shared-and-mapped.sh — Memory Meminfo / Memory Shared and Mapped.
#
# Повторяет панель «Memory Shared and Mapped» дашборда Node Exporter Full (rYdddlPWk).
# Mapped и Shmem: память под mmap-файлы и разделяемую память/tmpfs.
#
# Единица: bytes. Серии: Mapped – Memory mapped from files (e.g., libraries, mmap), Shmem – Shared memory used by processes and tmpfs, ShmemHugePages – Shared memory (shmem/tmpfs) allocated with HugePages, PMD Mapped – Shmem/tmpfs backed by Transparent HugePages (PMD).
#
#   memory-shared-and-mapped.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-shared-and-mapped.sh --selector '…' --since 6h --step 5m
#   memory-shared-and-mapped.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-shared-and-mapped.sh
METRIC="memory-meminfo__memory-shared-and-mapped"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Shared and Mapped"

read -r -d '' USAGE <<'EOF' || true
memory-shared-and-mapped.sh — Memory Meminfo / Memory Shared and Mapped.

Mapped и Shmem: память под mmap-файлы и разделяемую память/tmpfs.

Единица: bytes. Серии: Mapped – Memory mapped from files (e.g., libraries, mmap), Shmem – Shared memory used by processes and tmpfs, ShmemHugePages – Shared memory (shmem/tmpfs) allocated with HugePages, PMD Mapped – Shmem/tmpfs backed by Transparent HugePages (PMD).

Использование:
  memory-shared-and-mapped.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-shared-and-mapped.sh --selector '…' --since 6h --step 5m
  memory-shared-and-mapped.sh --selector '…' --json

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
  'plain|Mapped – Memory mapped from files (e.g., libraries, mmap)|node_memory_Mapped_bytes__SEL__'
  'plain|Shmem – Shared memory used by processes and tmpfs|node_memory_Shmem_bytes__SEL__'
  'plain|ShmemHugePages – Shared memory (shmem/tmpfs) allocated with HugePages|node_memory_ShmemHugePages_bytes__SEL__'
  'plain|PMD Mapped – Shmem/tmpfs backed by Transparent HugePages (PMD)|node_memory_ShmemPmdMapped_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
