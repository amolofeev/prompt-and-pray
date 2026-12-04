---
disabled: true
---

# Memory Meminfo

Строка 4 дашборда Node Exporter Full (`rYdddlPWk`).
Скрипты повторяют панели этой строки теми же PromQL-выражениями.

## Общие параметры

У всех скриптов строки одинаковый CLI:

| Флаг | Смысл |
|---|---|
| `--selector SEL` | обязателен, напр. `{job="node",instance="node-exporter:9100"}` |
| `--ds NAME\|UID` | prometheus-датасорс (по умолчанию — дефолтный) |
| `--since DUR` | диапазон от `now-DUR` (по умолчанию `1h`; UTC) |
| `--from T` / `--to T` | произвольный диапазон; времена — UTC |
| `--step DUR` | шаг диапазона (по умолчанию `1m`) |
| `--time T` | мгновенный срез вместо диапазона; времена — UTC |
| `--rate DUR` | окно `rate()` (по умолчанию = `--step`, как `$__rate_interval`) |
| `--mode M` | `summary` / `timeline` / `both` (по умолчанию `both`) |
| `--json` | машинный вывод |

Список целей и готовых селекторов: `.opencode/agents/observability-node-exporter/scripts/discover.sh`.

## Скрипты

| Скрипт | Панель | Единица | Серии |
|---|---|---|---|
| [`memory-committed.sh`](memory-committed.sh) | Memory Committed | bytes | Committed_AS – Memory promised to processes (not necessarily used), CommitLimit - Max allowable committed memory |
| [`memory-writeback-and-dirty.sh`](memory-writeback-and-dirty.sh) | Memory Writeback and Dirty | bytes | Writeback – Memory currently being flushed to disk, WritebackTmp – FUSE temporary writeback buffers, Dirty – Memory marked dirty (pending write to disk), NFS Unstable – Pages sent to NFS server, awaiting storage commit |
| [`memory-slab.sh`](memory-slab.sh) | Memory Slab | bytes | SUnreclaim – Non-reclaimable slab memory (kernel objects), SReclaimable – Potentially reclaimable slab memory (e.g., inode cache) |
| [`memory-shared-and-mapped.sh`](memory-shared-and-mapped.sh) | Memory Shared and Mapped | bytes | Mapped – Memory mapped from files (e.g., libraries, mmap), Shmem – Shared memory used by processes and tmpfs, ShmemHugePages – Shared memory (shmem/tmpfs) allocated with HugePages, PMD Mapped – Shmem/tmpfs backed by Transparent HugePages (PMD) |
| [`memory-lru-active-inactive.sh`](memory-lru-active-inactive.sh) | Memory LRU Active / Inactive (%) | percentunit | Inactive – Less recently used memory, more likely to be reclaimed, Active – Recently used memory, retained unless under pressure |
| [`memory-lru-active-inactive-detail.sh`](memory-lru-active-inactive-detail.sh) | Memory LRU Active / Inactive Detail | bytes | Inactive_file - File-backed memory on inactive LRU list, Inactive_anon – Anonymous memory on inactive LRU (incl. tmpfs & swap cache), Active_file - File-backed memory on active LRU list, Active_anon – Anonymous memory on active LRU (incl. tmpfs & swap cache) |
| [`memory-kernel-cpu-io.sh`](memory-kernel-cpu-io.sh) | Memory Kernel / CPU / IO | bytes | KernelStack – Kernel stack memory (per-thread, non-reclaimable), PerCPU – Dynamically allocated per-CPU memory (used by kernel modules), Bounce Memory – I/O buffer for DMA-limited devices |
| [`memory-vmalloc.sh`](memory-vmalloc.sh) | Memory Vmalloc | bytes | Vmalloc Free Chunk – Largest available block in vmalloc area, Vmalloc Total – Total size of the vmalloc memory area, Vmalloc Used – Portion of vmalloc area currently in use |
| [`memory-anonymous.sh`](memory-anonymous.sh) | Memory Anonymous | bytes | AnonHugePages – Anonymous memory using HugePages, AnonPages – Anonymous memory (non-file-backed) |
| [`memory-unevictable-and-mlocked.sh`](memory-unevictable-and-mlocked.sh) | Memory Unevictable and MLocked | bytes | Unevictable – Kernel-pinned memory (not swappable), Mlocked – Application-locked memory via mlock() |
| [`memory-directmap.sh`](memory-directmap.sh) | Memory DirectMap | bytes | DirectMap 1G – Memory mapped with 1GB pages, DirectMap 2M – Memory mapped with 2MB pages, DirectMap 4K – Memory mapped with 4KB pages |
| [`memory-hugepages.sh`](memory-hugepages.sh) | Memory HugePages | bytes | HugePages Used – Currently allocated, HugePages Reserved – Promised but unused, HugePages Surplus – Dynamic pool extension, HugePages Total – Reserved memory |

### memory-committed.sh — Memory Committed

Committed_AS против CommitLimit: сколько памяти обещано процессам и предел.

- **Единица:** `bytes`
- **Серии:** Committed_AS – Memory promised to processes (not necessarily used), CommitLimit - Max allowable committed memory
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-committed.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-writeback-and-dirty.sh — Memory Writeback and Dirty

Dirty/Writeback память: изменённые страницы, ждущие и идущие на диск.

- **Единица:** `bytes`
- **Серии:** Writeback – Memory currently being flushed to disk, WritebackTmp – FUSE temporary writeback buffers, Dirty – Memory marked dirty (pending write to disk), NFS Unstable – Pages sent to NFS server, awaiting storage commit
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-writeback-and-dirty.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-slab.sh — Memory Slab

Slab-память ядра: reclaimable и unreclaimable.

- **Единица:** `bytes`
- **Серии:** SUnreclaim – Non-reclaimable slab memory (kernel objects), SReclaimable – Potentially reclaimable slab memory (e.g., inode cache)
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-slab.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-shared-and-mapped.sh — Memory Shared and Mapped

Mapped и Shmem: память под mmap-файлы и разделяемую память/tmpfs.

- **Единица:** `bytes`
- **Серии:** Mapped – Memory mapped from files (e.g., libraries, mmap), Shmem – Shared memory used by processes and tmpfs, ShmemHugePages – Shared memory (shmem/tmpfs) allocated with HugePages, PMD Mapped – Shmem/tmpfs backed by Transparent HugePages (PMD)
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-shared-and-mapped.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-lru-active-inactive.sh — Memory LRU Active / Inactive (%)

Доля active/inactive страниц LRU от всей RAM.

- **Единица:** `percentunit`
- **Серии:** Inactive – Less recently used memory, more likely to be reclaimed, Active – Recently used memory, retained unless under pressure
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-lru-active-inactive.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-lru-active-inactive-detail.sh — Memory LRU Active / Inactive Detail

Детализация LRU: active/inactive отдельно для file-backed и anon-страниц.

- **Единица:** `bytes`
- **Серии:** Inactive_file - File-backed memory on inactive LRU list, Inactive_anon – Anonymous memory on inactive LRU (incl. tmpfs & swap cache), Active_file - File-backed memory on active LRU list, Active_anon – Anonymous memory on active LRU (incl. tmpfs & swap cache)
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-lru-active-inactive-detail.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-kernel-cpu-io.sh — Memory Kernel / CPU / IO

Память ядра: KernelStack, PerCPU, Bounce-буферы.

- **Единица:** `bytes`
- **Серии:** KernelStack – Kernel stack memory (per-thread, non-reclaimable), PerCPU – Dynamically allocated per-CPU memory (used by kernel modules), Bounce Memory – I/O buffer for DMA-limited devices
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-kernel-cpu-io.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-vmalloc.sh — Memory Vmalloc

Vmalloc: всего/использовано/крупнейший свободный блок.

- **Единица:** `bytes`
- **Серии:** Vmalloc Free Chunk – Largest available block in vmalloc area, Vmalloc Total – Total size of the vmalloc memory area, Vmalloc Used – Portion of vmalloc area currently in use
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-vmalloc.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-anonymous.sh — Memory Anonymous

Анонимная память: AnonPages и AnonHugePages.

- **Единица:** `bytes`
- **Серии:** AnonHugePages – Anonymous memory using HugePages, AnonPages – Anonymous memory (non-file-backed)
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-anonymous.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-unevictable-and-mlocked.sh — Memory Unevictable and MLocked

Невыгружаемая память: Unevictable и Mlocked.

- **Единица:** `bytes`
- **Серии:** Unevictable – Kernel-pinned memory (not swappable), Mlocked – Application-locked memory via mlock()
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-unevictable-and-mlocked.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-directmap.sh — Memory DirectMap

DirectMap: сколько памяти отображено страницами 4K/2M/1G.

- **Единица:** `bytes`
- **Серии:** DirectMap 1G – Memory mapped with 1GB pages, DirectMap 2M – Memory mapped with 2MB pages, DirectMap 4K – Memory mapped with 4KB pages
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-directmap.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-hugepages.sh — Memory HugePages

HugePages: used/reserved/surplus/total в байтах.

- **Единица:** `bytes`
- **Серии:** HugePages Used – Currently allocated, HugePages Reserved – Promised but unused, HugePages Surplus – Dynamic pool extension, HugePages Total – Reserved memory
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-hugepages.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
