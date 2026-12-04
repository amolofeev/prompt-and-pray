#!/usr/bin/env bash
# memory.sh — CPU / Memory / Net / Disk / Memory.
#
# Повторяет панель «Memory» дашборда Node Exporter Full (rYdddlPWk).
# Разбивка памяти: apps, page tables, swap cache, slab, cache, buffers, free, swap used, hardware corrupted.
#
# Единица: bytes. Серии: Apps - Memory used by user-space applications, PageTables - Memory used to map between virtual and physical memory addresses, SwapCache - Memory that keeps track of pages that have been fetched from swap but not yet been modified, Slab - Memory used by the kernel to cache data structures for its own use (caches like inode, dentry, etc), Cache - Parked file data (file content) cache, Buffers - Block device (e.g. harddisk) cache, Unused - Free memory unassigned, Swap - Swap space used, Hardware Corrupted - Amount of RAM that the kernel identified as corrupted / not working.
#
#   memory.sh --selector '{job="node",instance="node-exporter:9100"}'
#   memory.sh --selector '…' --since 6h --step 5m
#   memory.sh --selector '…' --json
#
# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,
#               --rate, --mode summary|timeline|both, --json, --help.
# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh

SCRIPT_NAME=memory.sh
METRIC="cpu-memory-net-disk__memory"
UNIT="bytes"
TITLE="CPU / Memory / Net / Disk / Memory"

read -r -d '' USAGE <<'EOF' || true
memory.sh — CPU / Memory / Net / Disk / Memory.

Разбивка памяти: apps, page tables, swap cache, slab, cache, buffers, free, swap used, hardware corrupted.

Единица: bytes. Серии: Apps - Memory used by user-space applications, PageTables - Memory used to map between virtual and physical memory addresses, SwapCache - Memory that keeps track of pages that have been fetched from swap but not yet been modified, Slab - Memory used by the kernel to cache data structures for its own use (caches like inode, dentry, etc), Cache - Parked file data (file content) cache, Buffers - Block device (e.g. harddisk) cache, Unused - Free memory unassigned, Swap - Swap space used, Hardware Corrupted - Amount of RAM that the kernel identified as corrupted / not working.

Использование:
  memory.sh --selector '{job="node",instance="node-exporter:9100"}' [флаги]
  memory.sh --selector '…' --since 6h --step 5m
  memory.sh --selector '…' --json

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
  'plain|Apps - Memory used by user-space applications|node_memory_MemTotal_bytes__SEL__ - node_memory_MemFree_bytes__SEL__ - node_memory_Buffers_bytes__SEL__ - node_memory_Cached_bytes__SEL__ - node_memory_Slab_bytes__SEL__ - node_memory_PageTables_bytes__SEL__ - node_memory_SwapCached_bytes__SEL__'
  'plain|PageTables - Memory used to map between virtual and physical memory addresses|node_memory_PageTables_bytes__SEL__'
  'plain|SwapCache - Memory that keeps track of pages that have been fetched from swap but not yet been modified|node_memory_SwapCached_bytes__SEL__'
  'plain|Slab - Memory used by the kernel to cache data structures for its own use (caches like inode, dentry, etc)|node_memory_Slab_bytes__SEL__'
  'plain|Cache - Parked file data (file content) cache|node_memory_Cached_bytes__SEL__'
  'plain|Buffers - Block device (e.g. harddisk) cache|node_memory_Buffers_bytes__SEL__'
  'plain|Unused - Free memory unassigned|node_memory_MemFree_bytes__SEL__'
  'plain|Swap - Swap space used|(node_memory_SwapTotal_bytes__SEL__ - node_memory_SwapFree_bytes__SEL__)'
  'plain|Hardware Corrupted - Amount of RAM that the kernel identified as corrupted / not working|node_memory_HardwareCorrupted_bytes__SEL__'
)

collect "${EXPRS[@]}"
render
