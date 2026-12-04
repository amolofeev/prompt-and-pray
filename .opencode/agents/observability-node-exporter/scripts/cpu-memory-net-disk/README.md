---
disabled: true
---

# CPU / Memory / Net / Disk

Строка 3 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`cpu.sh`](cpu.sh) | CPU | percentunit | System - Processes executing in kernel mode, User - Normal processes executing in user mode, Nice - Niced processes executing in user mode, Iowait - Waiting for I/O to complete, Irq - Servicing interrupts, Softirq - Servicing softirqs, Steal - Time spent in other operating systems when running in a virtualized environment, Idle - Waiting for something to happen, Guest CPU usage |
| [`memory.sh`](memory.sh) | Memory | bytes | Apps - Memory used by user-space applications, PageTables - Memory used to map between virtual and physical memory addresses, SwapCache - Memory that keeps track of pages that have been fetched from swap but not yet been modified, Slab - Memory used by the kernel to cache data structures for its own use (caches like inode, dentry, etc), Cache - Parked file data (file content) cache, Buffers - Block device (e.g. harddisk) cache, Unused - Free memory unassigned, Swap - Swap space used, Hardware Corrupted - Amount of RAM that the kernel identified as corrupted / not working |
| [`network-traffic.sh`](network-traffic.sh) | Network Traffic | bps | {{device}} - Rx in, {{device}} - Tx out |
| [`network-saturation.sh`](network-saturation.sh) | Network Saturation | percentunit | {{device}} - Rx in, {{device}} - Tx out |
| [`disk-iops.sh`](disk-iops.sh) | Disk IOps | iops | {{device}} - Read, {{device}} - Write |
| [`disk-throughput.sh`](disk-throughput.sh) | Disk Throughput | Bps | {{device}} - Read, {{device}} - Write |
| [`filesystem-space-available.sh`](filesystem-space-available.sh) | Filesystem Space Available | bytes | {{mountpoint}} |
| [`filesystem-used.sh`](filesystem-used.sh) | Filesystem Used | bytes | {{mountpoint}} |
| [`disk-i-o-utilization.sh`](disk-i-o-utilization.sh) | Disk I/O Utilization | percentunit | {{device}} |
| [`pressure-stall-information.sh`](pressure-stall-information.sh) | Pressure Stall Information | percentunit | CPU - Some, Memory - Some, Memory - Full, I/O - Some, I/O - Full, IRQ - Full |

### cpu.sh — CPU

CPU по режимам (system/user/nice/iowait/irq/softirq/steal/idle), нормировано на число ядер.

- **Единица:** `percentunit`
- **Серии:** System - Processes executing in kernel mode, User - Normal processes executing in user mode, Nice - Niced processes executing in user mode, Iowait - Waiting for I/O to complete, Irq - Servicing interrupts, Softirq - Servicing softirqs, Steal - Time spent in other operating systems when running in a virtualized environment, Idle - Waiting for something to happen, Guest CPU usage
- **Запросов в панели:** 9

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/cpu.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory.sh — Memory

Разбивка памяти: apps, page tables, swap cache, slab, cache, buffers, free, swap used, hardware corrupted.

- **Единица:** `bytes`
- **Серии:** Apps - Memory used by user-space applications, PageTables - Memory used to map between virtual and physical memory addresses, SwapCache - Memory that keeps track of pages that have been fetched from swap but not yet been modified, Slab - Memory used by the kernel to cache data structures for its own use (caches like inode, dentry, etc), Cache - Parked file data (file content) cache, Buffers - Block device (e.g. harddisk) cache, Unused - Free memory unassigned, Swap - Swap space used, Hardware Corrupted - Amount of RAM that the kernel identified as corrupted / not working
- **Запросов в панели:** 9

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/memory.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic.sh — Network Traffic

Сетевой трафик rx/tx по интерфейсам в бит/с.

- **Единица:** `bps`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/network-traffic.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-saturation.sh — Network Saturation

Насыщение интерфейса: доля от максимальной скорости линка (rx/tx).

- **Единица:** `percentunit`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/network-saturation.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-iops.sh — Disk IOps

IOPS диска: завершённые чтения/записи в секунду по устройствам.

- **Единица:** `iops`
- **Серии:** {{device}} - Read, {{device}} - Write
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/disk-iops.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-throughput.sh — Disk Throughput

Throughput диска: байты чтения/записи в секунду по устройствам.

- **Единица:** `Bps`
- **Серии:** {{device}} - Read, {{device}} - Write
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/disk-throughput.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### filesystem-space-available.sh — Filesystem Space Available

Свободное место на ФС в байтах по mountpoint.

- **Единица:** `bytes`
- **Серии:** {{mountpoint}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/filesystem-space-available.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### filesystem-used.sh — Filesystem Used

Занятое место на ФС в байтах (size − avail) по mountpoint.

- **Единица:** `bytes`
- **Серии:** {{mountpoint}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/filesystem-used.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-i-o-utilization.sh — Disk I/O Utilization

Занятость диска: доля времени, когда устройство активно обслуживало IO.

- **Единица:** `percentunit`
- **Серии:** {{device}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/disk-i-o-utilization.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### pressure-stall-information.sh — Pressure Stall Information

PSI: some/full по CPU, памяти и IO — насколько задачи стоят в ожидании.

- **Единица:** `percentunit`
- **Серии:** CPU - Some, Memory - Some, Memory - Full, I/O - Some, I/O - Full, IRQ - Full
- **Запросов в панели:** 6

```bash
.opencode/agents/observability-node-exporter/scripts/cpu-memory-net-disk/pressure-stall-information.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
