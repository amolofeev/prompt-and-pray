#!/usr/bin/env bash
# memory-kernel-cpu-io.sh — Memory Meminfo / Memory Kernel / CPU / IO.
#
# Повторяет панель «Memory Kernel / CPU / IO» дашборда Node Exporter Full (rYdddlPWk).
# Память ядра: KernelStack, PerCPU, Bounce-буферы.
#
# Единица: bytes. Серии: KernelStack – Kernel stack memory (per-thread, non-reclaimable), PerCPU – Dynamically allocated per-CPU memory (used by kernel modules), Bounce Memory – I/O buffer for DMA-limited devices.
#
#   memory-kernel-cpu-io.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory-kernel-cpu-io.sh --selector '…' --since 6h --step 5m
#   memory-kernel-cpu-io.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory-kernel-cpu-io.sh
METRIC="memory-meminfo__memory-kernel-cpu-io"
UNIT="bytes"
TITLE="Memory Meminfo / Memory Kernel / CPU / IO"

read -r -d '' USAGE <<'EOF' || true
memory-kernel-cpu-io.sh — Memory Meminfo / Memory Kernel / CPU / IO.

Память ядра: KernelStack, PerCPU, Bounce-буферы.

Единица: bytes. Серии: KernelStack – Kernel stack memory (per-thread, non-reclaimable), PerCPU – Dynamically allocated per-CPU memory (used by kernel modules), Bounce Memory – I/O buffer for DMA-limited devices.

Использование:
  memory-kernel-cpu-io.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory-kernel-cpu-io.sh --selector '…' --since 6h --step 5m
  memory-kernel-cpu-io.sh --selector '…' --json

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
  'plain|KernelStack – Kernel stack memory (per-thread, non-reclaimable)|node_memory_KernelStack_bytes__SEL__'
  'plain|PerCPU – Dynamically allocated per-CPU memory (used by kernel modules)|node_memory_Percpu_bytes__SEL__'
  'plain|Bounce Memory – I/O buffer for DMA-limited devices|node_memory_Bounce_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
