# Каталог дашборда «Node Exporter Full» (`rYdddlPWk`)

Источник — экспорт дашборда через `gcx dashboards get rYdddlPWk`.

## Переменные дашборда

| Переменная | Что задаёт | Как получается |
|---|---|---|
| `ds_prometheus` | Datasource | выбор датасорса |
| `job` | Job | label_values(node_uname_info, job) |
| `nodename` | Nodename | label_values(node_uname_info{job="$job"}, nodename) |
| `node` | Instance | label_values(node_uname_info{job="$job", nodename="$nodename"}, instance) |

## Строки (row) и панели

| # | Строка | Панелей | О чём блок |
|---|---|---|---|
| 1 | Quick CPU / Mem / Disk | 11 | Сводка «здоровья» узла: давление PSI (CPU/память/IO/IRQ), занятость CPU, load, RAM/swap/корневая ФС и справочные величины (ядра, объёмы, uptime). |
| 2 | Basic CPU / Mem / Net / Disk | 4 | Четыре базовых тренда: CPU по типам активности, память (total/used/cache/free/swap), сеть по интерфейсам, заполнение дисков. |
| 3 | CPU / Memory / Net / Disk | 10 | Детальные тренды CPU по режимам, разбивка памяти, сеть и насыщение линка, IOPS/throughput/занятость диска, давление PSI. |
| 4 | Memory Meminfo | 12 | Детальная разбивка памяти из /proc/meminfo: committed, dirty/writeback, slab, shared, LRU, vmalloc, hugepages и т.п. |
| 5 | Memory Vmstat | 4 | Активность страниц памяти: page in/out, swap in/out, page faults, счётчик OOM-killer. |
| 6 | System Timesync | 6 | Синхронизация времени: дрейф NTP, PLL, статус sync, PPS-точность и события. |
| 7 | System Processes | 6 | Процессы: runnable/blocked, состояния, форки, насыщение CPU по ядрам, лимиты PID и потоков. |
| 8 | System Misc | 6 | Системная мелочь: context switches, load average, частоты CPU, таймслайсы планировщика, IRQ по типам, entropy. |
| 9 | Hardware Misc | 4 | Железо: температуры сенсоров, кулеры, статус питания, обороты вентиляторов. |
| 10 | Systemd | 4 | systemd: состояние юнитов и сокеты (текущие/принятые/отказанные соединения). |
| 11 | Storage Disk | 9 | Диск: IOPS, байты/с, средняя задержка, очереди, merged-запросы, занятость, TRIM/flush. |
| 12 | Storage Filesystem | 4 | Файловые системы: file descriptors, свободные inodes, read-only/ошибки, ёмкость inodes. |
| 13 | Network Traffic | 15 | Сеть по интерфейсам: пакеты, ошибки, дропы, compressed/multicast/frame/fifo/collision, ARP, conntrack, статус линка, скорость, MTU. |
| 14 | Network Sockstat | 10 | Сокеты: TCP/UDP/FRAG/RAW, память сокетов, softnet (processed/dropped/squeezed/RPS). |
| 15 | Network Netstat | 14 | Сетевые счётчики /proc/net/netstat: объёмы и ошибки IP/TCP/UDP/ICMP, состояния TCP-соединений и очереди. |
| 16 | Node Exporter | 5 | Здоровье самого node_exporter: время скрейпа по коллекторам, CPU/память/FD процесса, успешность коллекторов. |

---

## 1. Quick CPU / Mem / Disk

Сводка «здоровья» узла: давление PSI (CPU/память/IO/IRQ), занятость CPU, load, RAM/swap/корневая ФС и справочные величины (ядра, объёмы, uptime).

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Pressure** | bargauge | Давление на ресурсы по PSI (CPU/Mem/IO/Irq): доля времени, когда задачи ждут ресурс. |
| **CPU Busy** | gauge | Общая занятость CPU в % (среднее по ядрам), считается как 1 − idle. |
| **Sys Load** | gauge | Load average (1m), пересчитанный в % от числа ядер: >100% — очередь на CPU. |
| **RAM Used** | gauge | Реально занятая RAM в % (MemTotal − MemAvailable), без кешей и reclaimable. |
| **SWAP Used** | gauge | Занятость swap в %; при SwapTotal=0 даёт 0 (swap выключен). |
| **Root FS Used** | gauge | Заполнение корневой ФС / в %. |
| **CPU Cores** | stat | Число ядер CPU. |
| **RAM Total** | stat | Всего RAM в байтах. |
| **SWAP Total** | stat | Всего swap в байтах (0 = swap выключен). |
| **RootFS Total** | stat | Общий размер корневой ФС в байтах. |
| **Uptime** | stat | Uptime — время с загрузки (с). |

<details><summary>PromQL этого блока</summary>

**Pressure** (`percentunit`)

```promql
rate(node_pressure_cpu_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # CPU
rate(node_pressure_memory_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # Mem
rate(node_pressure_io_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # I/O
rate(node_pressure_irq_stalled_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # Irq
```

**CPU Busy** (`percent`)

```promql
100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle",instance="$node",job="$job"}[$__rate_interval])))
```

**Sys Load** (`percent`)

```promql
scalar(node_load1{instance="$node",job="$job"}) * 100 / count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu))
```

**RAM Used** (`percent`)

```promql
clamp_min((1 - (node_memory_MemAvailable_bytes{instance="$node", job="$job"} / node_memory_MemTotal_bytes{instance="$node", job="$job"})) * 100, 0)
```

**SWAP Used** (`percent`)

```promql
(node_memory_SwapTotal_bytes{instance="$node",job="$job"} > bool 0) * ((node_memory_SwapTotal_bytes{instance="$node",job="$job"} - node_memory_SwapFree_bytes{instance="$node",job="$job"}) / (node_memory_SwapTotal_bytes{instance="$node",job="$job"})) * 100
```

**Root FS Used** (`percent`)

```promql
( (node_filesystem_size_bytes{instance="$node", job="$job", mountpoint="/", fstype!="rootfs"} - node_filesystem_avail_bytes{instance="$node", job="$job", mountpoint="/", fstype!="rootfs"}) / node_filesystem_size_bytes{instance="$node", job="$job", mountpoint="/", fstype!="rootfs"} ) * 100
```

**CPU Cores** (`short`)

```promql
count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu))   # __auto
```

**RAM Total** (`bytes`)

```promql
node_memory_MemTotal_bytes{instance="$node",job="$job"}
```

**SWAP Total** (`bytes`)

```promql
node_memory_SwapTotal_bytes{instance="$node",job="$job"}
```

**RootFS Total** (`bytes`)

```promql
node_filesystem_size_bytes{instance="$node",job="$job",mountpoint="/",fstype!="rootfs"}
```

**Uptime** (`s`)

```promql
node_time_seconds{instance="$node",job="$job"} - node_boot_time_seconds{instance="$node",job="$job"}
```

</details>

## 2. Basic CPU / Mem / Net / Disk

Четыре базовых тренда: CPU по типам активности, память (total/used/cache/free/swap), сеть по интерфейсам, заполнение дисков.

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **CPU Basic** | timeseries | CPU busy vs idle по типам активности: system, user, iowait, IRQ, прочее, idle (доли, а не %). |
| **Memory Basic** | timeseries | Память и swap: total, used, cache+buffer, free, swap used (байты). |
| **Network Traffic Basic** | timeseries | Сетевой трафик по интерфейсам: rx/tx в бит/с. |
| **Disk Space Used Basic** | timeseries | Заполнение каждой ФС в % по mountpoint. |

<details><summary>PromQL этого блока</summary>

**CPU Basic** (`percentunit`)

```promql
avg(rate(node_cpu_seconds_total{instance="$node",job="$job", mode="system"}[$__rate_interval]))   # Busy System
avg(rate(node_cpu_seconds_total{instance="$node",job="$job", mode="user"}[$__rate_interval]))   # Busy User
avg(rate(node_cpu_seconds_total{instance="$node",job="$job", mode="iowait"}[$__rate_interval]))   # Busy Iowait
avg(sum without(mode) (rate(node_cpu_seconds_total{instance="$node",job="$job", mode=~".*irq"}[$__rate_interval])))   # Busy IRQs
avg(sum without (mode) (rate(node_cpu_seconds_total{instance="$node",job="$job", mode!='idle',mode!='user',mode!='system',mode!='iowait',mode!='irq',mode!='softirq'}[$__rate_interval])))   # Busy Other
avg(rate(node_cpu_seconds_total{instance="$node",job="$job", mode="idle"}[$__rate_interval]))   # Idle
```

**Memory Basic** (`bytes`)

```promql
node_memory_MemTotal_bytes{instance="$node",job="$job"}   # Total
node_memory_MemTotal_bytes{instance="$node",job="$job"} - node_memory_MemFree_bytes{instance="$node",job="$job"} - (node_memory_Cached_bytes{instance="$node",job="$job"} + node_memory_Buffers_bytes{instance="$node",job="$job"} + node_memory_SReclaimable_bytes{instance="$node",job="$job"})   # Used
node_memory_Cached_bytes{instance="$node",job="$job"} + node_memory_Buffers_bytes{instance="$node",job="$job"} + node_memory_SReclaimable_bytes{instance="$node",job="$job"}   # Cache + Buffer
node_memory_MemFree_bytes{instance="$node",job="$job"}   # Free
(node_memory_SwapTotal_bytes{instance="$node",job="$job"} - node_memory_SwapFree_bytes{instance="$node",job="$job"})   # Swap used
```

**Network Traffic Basic** (`bps`)

```promql
rate(node_network_receive_bytes_total{instance="$node",job="$job"}[$__rate_interval])*8   # Rx {{device}}
rate(node_network_transmit_bytes_total{instance="$node",job="$job"}[$__rate_interval])*8   # Tx {{device}}
```

**Disk Space Used Basic** (`percent`)

```promql
((node_filesystem_size_bytes{instance="$node", job="$job", device!~'rootfs'} - node_filesystem_avail_bytes{instance="$node", job="$job", device!~'rootfs'}) / node_filesystem_size_bytes{instance="$node", job="$job", device!~'rootfs'}) * 100   # {{mountpoint}}
```

</details>

## 3. CPU / Memory / Net / Disk

Детальные тренды CPU по режимам, разбивка памяти, сеть и насыщение линка, IOPS/throughput/занятость диска, давление PSI.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **CPU** | timeseries | CPU по режимам (system/user/nice/iowait/irq/softirq/steal/idle), нормировано на число ядер. |
| **Memory** | timeseries | Разбивка памяти: apps, page tables, swap cache, slab, cache, buffers, free, swap used, hardware corrupted. |
| **Network Traffic** | timeseries | Сетевой трафик rx/tx по интерфейсам в бит/с. |
| **Network Saturation** | timeseries | Насыщение интерфейса: доля от максимальной скорости линка (rx/tx). |
| **Disk IOps** | timeseries | IOPS диска: завершённые чтения/записи в секунду по устройствам. |
| **Disk Throughput** | timeseries | Throughput диска: байты чтения/записи в секунду по устройствам. |
| **Filesystem Space Available** | timeseries | Свободное место на ФС в байтах по mountpoint. |
| **Filesystem Used** | timeseries | Занятое место на ФС в байтах (size − avail) по mountpoint. |
| **Disk I/O Utilization** | timeseries | Занятость диска: доля времени, когда устройство активно обслуживало IO. |
| **Pressure Stall Information** | timeseries | PSI: some/full по CPU, памяти и IO — насколько задачи стоят в ожидании. |

<details><summary>PromQL этого блока</summary>

**CPU** (`percentunit`)

```promql
sum(rate(node_cpu_seconds_total{mode="system",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # System - Processes executing in kernel mode
sum(rate(node_cpu_seconds_total{mode="user",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # User - Normal processes executing in user mode
sum(rate(node_cpu_seconds_total{mode="nice",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # Nice - Niced processes executing in user mode
sum(rate(node_cpu_seconds_total{mode="iowait",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # Iowait - Waiting for I/O to complete
sum(rate(node_cpu_seconds_total{mode="irq",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # Irq - Servicing interrupts
sum(rate(node_cpu_seconds_total{mode="softirq",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # Softirq - Servicing softirqs
sum(rate(node_cpu_seconds_total{mode="steal",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # Steal - Time spent in other operating systems when running in a virtualized environment
sum(rate(node_cpu_seconds_total{mode="idle",instance="$node",job="$job"}[$__rate_interval])) / scalar(count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu)))   # Idle - Waiting for something to happen
sum by(instance) (rate(node_cpu_guest_seconds_total{instance="$node",job="$job"}[$__rate_interval])) / on(instance) group_left sum by (instance)((rate(node_cpu_seconds_total{instance="$node",job="$job"}[$__rate_interval]))) > 0   # Guest CPU usage
```

**Memory** (`bytes`)

```promql
node_memory_MemTotal_bytes{instance="$node",job="$job"} - node_memory_MemFree_bytes{instance="$node",job="$job"} - node_memory_Buffers_bytes{instance="$node",job="$job"} - node_memory_Cached_bytes{instance="$node",job="$job"} - node_memory_Slab_bytes{instance="$node",job="$job"} - node_memory_PageTables_bytes{instance="$node",job="$job"} - node_memory_SwapCached_bytes{instance="$node",job="$job"}   # Apps - Memory used by user-space applications
node_memory_PageTables_bytes{instance="$node",job="$job"}   # PageTables - Memory used to map between virtual and physical memory addresses
node_memory_SwapCached_bytes{instance="$node",job="$job"}   # SwapCache - Memory that keeps track of pages that have been fetched from swap but not yet been modified
node_memory_Slab_bytes{instance="$node",job="$job"}   # Slab - Memory used by the kernel to cache data structures for its own use (caches like inode, dentry, etc)
node_memory_Cached_bytes{instance="$node",job="$job"}   # Cache - Parked file data (file content) cache
node_memory_Buffers_bytes{instance="$node",job="$job"}   # Buffers - Block device (e.g. harddisk) cache
node_memory_MemFree_bytes{instance="$node",job="$job"}   # Unused - Free memory unassigned
(node_memory_SwapTotal_bytes{instance="$node",job="$job"} - node_memory_SwapFree_bytes{instance="$node",job="$job"})   # Swap - Swap space used
node_memory_HardwareCorrupted_bytes{instance="$node",job="$job"}   # Hardware Corrupted - Amount of RAM that the kernel identified as corrupted / not working
```

**Network Traffic** (`bps`)

```promql
rate(node_network_receive_bytes_total{instance="$node",job="$job"}[$__rate_interval])*8   # {{device}} - Rx in
rate(node_network_transmit_bytes_total{instance="$node",job="$job"}[$__rate_interval])*8   # {{device}} - Tx out
```

**Network Saturation** (`percentunit`)

```promql
(node_network_speed_bytes{instance="$node",job="$job"} > bool 0) * (rate(node_network_receive_bytes_total{instance="$node",job="$job"}[$__rate_interval]) / node_network_speed_bytes{instance="$node",job="$job"})   # {{device}} - Rx in
(node_network_speed_bytes{instance="$node",job="$job"} > bool 0) * (rate(node_network_transmit_bytes_total{instance="$node",job="$job"}[$__rate_interval]) / node_network_speed_bytes{instance="$node",job="$job"})   # {{device}} - Tx out
```

**Disk IOps** (`iops`)

```promql
rate(node_disk_reads_completed_total{instance="$node",job="$job",device=~"[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+"}[$__rate_interval])   # {{device}} - Read
rate(node_disk_writes_completed_total{instance="$node",job="$job",device=~"[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+"}[$__rate_interval])   # {{device}} - Write
```

**Disk Throughput** (`Bps`)

```promql
rate(node_disk_read_bytes_total{instance="$node",job="$job",device=~"[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+"}[$__rate_interval])   # {{device}} - Read
rate(node_disk_written_bytes_total{instance="$node",job="$job",device=~"[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+"}[$__rate_interval])   # {{device}} - Write
```

**Filesystem Space Available** (`bytes`)

```promql
node_filesystem_avail_bytes{instance="$node",job="$job",device!~'rootfs'}   # {{mountpoint}}
```

**Filesystem Used** (`bytes`)

```promql
node_filesystem_size_bytes{instance="$node",job="$job",device!~'rootfs'} - node_filesystem_avail_bytes{instance="$node",job="$job",device!~'rootfs'}   # {{mountpoint}}
```

**Disk I/O Utilization** (`percentunit`)

```promql
rate(node_disk_io_time_seconds_total{instance="$node",job="$job",device=~"[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+"} [$__rate_interval])   # {{device}}
```

**Pressure Stall Information** (`percentunit`)

```promql
rate(node_pressure_cpu_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # CPU - Some
rate(node_pressure_memory_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # Memory - Some
rate(node_pressure_memory_stalled_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # Memory - Full
rate(node_pressure_io_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # I/O - Some
rate(node_pressure_io_stalled_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # I/O - Full
rate(node_pressure_irq_stalled_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # IRQ - Full
```

</details>

## 4. Memory Meminfo

Детальная разбивка памяти из /proc/meminfo: committed, dirty/writeback, slab, shared, LRU, vmalloc, hugepages и т.п.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Memory Committed** | timeseries | Committed_AS против CommitLimit: сколько памяти обещано процессам и предел. |
| **Memory Writeback and Dirty** | timeseries | Dirty/Writeback память: изменённые страницы, ждущие и идущие на диск. |
| **Memory Slab** | timeseries | Slab-память ядра: reclaimable и unreclaimable. |
| **Memory Shared and Mapped** | timeseries | Mapped и Shmem: память под mmap-файлы и разделяемую память/tmpfs. |
| **Memory LRU Active / Inactive (%)** | timeseries | Доля active/inactive страниц LRU от всей RAM. |
| **Memory LRU Active / Inactive Detail** | timeseries | Детализация LRU: active/inactive отдельно для file-backed и anon-страниц. |
| **Memory Kernel / CPU / IO** | timeseries | Память ядра: KernelStack, PerCPU, Bounce-буферы. |
| **Memory Vmalloc** | timeseries | Vmalloc: всего/использовано/крупнейший свободный блок. |
| **Memory Anonymous** | timeseries | Анонимная память: AnonPages и AnonHugePages. |
| **Memory Unevictable and MLocked** | timeseries | Невыгружаемая память: Unevictable и Mlocked. |
| **Memory DirectMap** | timeseries | DirectMap: сколько памяти отображено страницами 4K/2M/1G. |
| **Memory HugePages** | timeseries | HugePages: used/reserved/surplus/total в байтах. |

<details><summary>PromQL этого блока</summary>

**Memory Committed** (`bytes`)

```promql
node_memory_Committed_AS_bytes{instance="$node",job="$job"}   # Committed_AS – Memory promised to processes (not necessarily used)
node_memory_CommitLimit_bytes{instance="$node",job="$job"}   # CommitLimit - Max allowable committed memory
```

**Memory Writeback and Dirty** (`bytes`)

```promql
node_memory_Writeback_bytes{instance="$node",job="$job"}   # Writeback – Memory currently being flushed to disk
node_memory_WritebackTmp_bytes{instance="$node",job="$job"}   # WritebackTmp – FUSE temporary writeback buffers
node_memory_Dirty_bytes{instance="$node",job="$job"}   # Dirty – Memory marked dirty (pending write to disk)
node_memory_NFS_Unstable_bytes{instance="$node",job="$job"}   # NFS Unstable – Pages sent to NFS server, awaiting storage commit
```

**Memory Slab** (`bytes`)

```promql
node_memory_SUnreclaim_bytes{instance="$node",job="$job"}   # SUnreclaim – Non-reclaimable slab memory (kernel objects)
node_memory_SReclaimable_bytes{instance="$node",job="$job"}   # SReclaimable – Potentially reclaimable slab memory (e.g., inode cache)
```

**Memory Shared and Mapped** (`bytes`)

```promql
node_memory_Mapped_bytes{instance="$node",job="$job"}   # Mapped – Memory mapped from files (e.g., libraries, mmap)
node_memory_Shmem_bytes{instance="$node",job="$job"}   # Shmem – Shared memory used by processes and tmpfs
node_memory_ShmemHugePages_bytes{instance="$node",job="$job"}   # ShmemHugePages – Shared memory (shmem/tmpfs) allocated with HugePages
node_memory_ShmemPmdMapped_bytes{instance="$node",job="$job"}   # PMD Mapped – Shmem/tmpfs backed by Transparent HugePages (PMD)
```

**Memory LRU Active / Inactive (%)** (`percentunit`)

```promql
(node_memory_Inactive_bytes{instance="$node",job="$job"}) / (node_memory_MemTotal_bytes{instance="$node",job="$job"})   # Inactive – Less recently used memory, more likely to be reclaimed
(node_memory_Active_bytes{instance="$node",job="$job"}) / (node_memory_MemTotal_bytes{instance="$node",job="$job"})   # Active – Recently used memory, retained unless under pressure
```

**Memory LRU Active / Inactive Detail** (`bytes`)

```promql
node_memory_Inactive_file_bytes{instance="$node",job="$job"}   # Inactive_file - File-backed memory on inactive LRU list
node_memory_Inactive_anon_bytes{instance="$node",job="$job"}   # Inactive_anon – Anonymous memory on inactive LRU (incl. tmpfs & swap cache)
node_memory_Active_file_bytes{instance="$node",job="$job"}   # Active_file - File-backed memory on active LRU list
node_memory_Active_anon_bytes{instance="$node",job="$job"}   # Active_anon – Anonymous memory on active LRU (incl. tmpfs & swap cache)
```

**Memory Kernel / CPU / IO** (`bytes`)

```promql
node_memory_KernelStack_bytes{instance="$node",job="$job"}   # KernelStack – Kernel stack memory (per-thread, non-reclaimable)
node_memory_Percpu_bytes{instance="$node",job="$job"}   # PerCPU – Dynamically allocated per-CPU memory (used by kernel modules)
node_memory_Bounce_bytes{instance="$node",job="$job"}   # Bounce Memory – I/O buffer for DMA-limited devices
```

**Memory Vmalloc** (`bytes`)

```promql
node_memory_VmallocChunk_bytes{instance="$node",job="$job"}   # Vmalloc Free Chunk – Largest available block in vmalloc area
node_memory_VmallocTotal_bytes{instance="$node",job="$job"}   # Vmalloc Total – Total size of the vmalloc memory area
node_memory_VmallocUsed_bytes{instance="$node",job="$job"}   # Vmalloc Used – Portion of vmalloc area currently in use
```

**Memory Anonymous** (`bytes`)

```promql
node_memory_AnonHugePages_bytes{instance="$node",job="$job"}   # AnonHugePages – Anonymous memory using HugePages
node_memory_AnonPages_bytes{instance="$node",job="$job"}   # AnonPages – Anonymous memory (non-file-backed)
```

**Memory Unevictable and MLocked** (`bytes`)

```promql
node_memory_Unevictable_bytes{instance="$node",job="$job"}   # Unevictable – Kernel-pinned memory (not swappable)
node_memory_Mlocked_bytes{instance="$node",job="$job"}   # Mlocked – Application-locked memory via mlock()
```

**Memory DirectMap** (`bytes`)

```promql
node_memory_DirectMap1G_bytes{instance="$node",job="$job"}   # DirectMap 1G – Memory mapped with 1GB pages
node_memory_DirectMap2M_bytes{instance="$node",job="$job"}   # DirectMap 2M – Memory mapped with 2MB pages
node_memory_DirectMap4k_bytes{instance="$node",job="$job"}   # DirectMap 4K – Memory mapped with 4KB pages
```

**Memory HugePages** (`bytes`)

```promql
(node_memory_HugePages_Total{instance="$node",job="$job"} - node_memory_HugePages_Free{instance="$node",job="$job"}) * node_memory_Hugepagesize_bytes{instance="$node",job="$job"}   # HugePages Used – Currently allocated
node_memory_HugePages_Rsvd{instance="$node",job="$job"} * node_memory_Hugepagesize_bytes{instance="$node",job="$job"}   # HugePages Reserved – Promised but unused
node_memory_HugePages_Surp{instance="$node",job="$job"} * node_memory_Hugepagesize_bytes{instance="$node",job="$job"}   # HugePages Surplus – Dynamic pool extension
node_memory_HugePages_Total{instance="$node",job="$job"} * node_memory_Hugepagesize_bytes{instance="$node",job="$job"}   # HugePages Total – Reserved memory
```

</details>

## 5. Memory Vmstat

Активность страниц памяти: page in/out, swap in/out, page faults, счётчик OOM-killer.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Memory Pages In / Out** | timeseries | Page in/out: скорость чтения/записи страниц с диска (/proc/vmstat). |
| **Memory Pages Swap In / Out** | timeseries | Swap in/out: скорость подкачки страниц. |
| **Memory Page Faults** | timeseries | Page faults: всего, major (с диска) и minor (без диска) в секунду. |
| **OOM Killer** | timeseries | OOM-killer: скорость убийств процессов из-за нехватки памяти (норма 0). |

<details><summary>PromQL этого блока</summary>

**Memory Pages In / Out** (`ops`)

```promql
rate(node_vmstat_pgpgin{instance="$node",job="$job"}[$__rate_interval])   # Pagesin - Page in ops
rate(node_vmstat_pgpgout{instance="$node",job="$job"}[$__rate_interval])   # Pagesout - Page out ops
```

**Memory Pages Swap In / Out** (`ops`)

```promql
rate(node_vmstat_pswpin{instance="$node",job="$job"}[$__rate_interval])   # Pswpin - Pages swapped in
rate(node_vmstat_pswpout{instance="$node",job="$job"}[$__rate_interval])   # Pswpout - Pages swapped out
```

**Memory Page Faults** (`ops`)

```promql
rate(node_vmstat_pgfault{instance="$node",job="$job"}[$__rate_interval])   # Pgfault - Page major and minor fault ops
rate(node_vmstat_pgmajfault{instance="$node",job="$job"}[$__rate_interval])   # Pgmajfault - Major page fault ops
rate(node_vmstat_pgfault{instance="$node",job="$job"}[$__rate_interval]) - rate(node_vmstat_pgmajfault{instance="$node",job="$job"}[$__rate_interval])   # Pgminfault - Minor page fault ops
```

**OOM Killer** (`ops`)

```promql
rate(node_vmstat_oom_kill{instance="$node",job="$job"}[$__rate_interval])   # OOM Kills
```

</details>

## 6. System Timesync

Синхронизация времени: дрейф NTP, PLL, статус sync, PPS-точность и события.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Time Synchronized Drift** | timeseries | Дрейф часов: оценённая и максимальная ошибка, смещение относительно эталона. |
| **Time PLL Adjust** | timeseries | PLL time constant: скорость/стабильность подстройки часов. |
| **Time Synchronized Status** | timeseries | Статус синхронизации времени (1 = ок) и коэффициент частотной подстройки. |
| **PPS Frequency / Stability** | timeseries | PPS: частотное смещение и стабильность (джиттер) в Гц. |
| **PPS Time Accuracy** | timeseries | PPS: джиттер и сдвиг относительно системных часов. |
| **PPS Sync Events** | timeseries | PPS: события калибровки, ошибок и превышения стабильности в секунду. |

<details><summary>PromQL этого блока</summary>

**Time Synchronized Drift** (`s`)

```promql
node_timex_estimated_error_seconds{instance="$node",job="$job"}   # Estimated error
node_timex_offset_seconds{instance="$node",job="$job"}   # Offset local vs reference
node_timex_maxerror_seconds{instance="$node",job="$job"}   # Maximum error
```

**Time PLL Adjust** (`short`)

```promql
node_timex_loop_time_constant{instance="$node",job="$job"}   # PLL Time Constant
```

**Time Synchronized Status** (`short`)

```promql
node_timex_sync_status{instance="$node",job="$job"}   # Sync status (1 = ok)
node_timex_frequency_adjustment_ratio{instance="$node",job="$job"}   # Frequency Adjustment
```

**PPS Frequency / Stability** (`hertz`)

```promql
node_timex_pps_frequency_hertz{instance="$node",job="$job"}   # PPS Frequency Offset
node_timex_pps_stability_hertz{instance="$node",job="$job"}   # PPS Frequency Stability
```

**PPS Time Accuracy** (`s`)

```promql
node_timex_pps_jitter_seconds{instance="$node",job="$job"}   # PPS Jitter
node_timex_pps_shift_seconds{instance="$node",job="$job"}   # PPS Shift
```

**PPS Sync Events** (`ops`)

```promql
rate(node_timex_pps_calibration_total{instance="$node",job="$job"}[$__rate_interval])   # PPS Calibrations/sec
rate(node_timex_pps_error_total{instance="$node",job="$job"}[$__rate_interval])   # PPS Errors/sec
rate(node_timex_pps_stability_exceeded_total{instance="$node",job="$job"}[$__rate_interval])   # PPS Stability Exceeded/sec
rate(node_timex_pps_jitter_total{instance="$node",job="$job"}[$__rate_interval])   # PPS Jitter Events/sec
```

</details>

## 7. System Processes

Процессы: runnable/blocked, состояния, форки, насыщение CPU по ядрам, лимиты PID и потоков.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Processes Status** | timeseries | Процессы: blocked (ждут IO) и running (готовы к CPU). |
| **Processes Detailed States** | timeseries | Процессы по состояниям (running/sleeping/zombie); нужен collector.processes. |
| **Processes Forks** | timeseries | Форки: скорость создания процессов в секунду. |
| **CPU Saturation per Core** | timeseries | Насыщение CPU по ядрам: доля ожидания в очереди от (running+waiting). |
| **PIDs Number and Limit** | timeseries | Занятые PID и максимальный лимит. |
| **Threads Number and Limit** | timeseries | Занятые потоки и максимальный лимит потоков. |

<details><summary>PromQL этого блока</summary>

**Processes Status** (`short`)

```promql
node_procs_blocked{instance="$node",job="$job"}   # Blocked (I/O Wait)
node_procs_running{instance="$node",job="$job"}   # Runnable (Ready for CPU)
```

**Processes Detailed States** (`short`)

```promql
node_processes_state{instance="$node",job="$job"}   # {{ state }}
```

**Processes Forks** (`ops`)

```promql
rate(node_forks_total{instance="$node",job="$job"}[$__rate_interval])   # Process Forks per second
```

**CPU Saturation per Core** (`percentunit`)

```promql
((rate(node_schedstat_running_seconds_total{instance="$node",job="$job"}[$__rate_interval]) + rate(node_schedstat_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])) > bool 0) * (rate(node_schedstat_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval]) / (rate(node_schedstat_running_seconds_total{instance="$node",job="$job"}[$__rate_interval]) + rate(node_schedstat_waiting_seconds_total{instance="$node",job="$job"}[$__rate_interval])))   # CPU {{cpu}}
```

**PIDs Number and Limit** (`short`)

```promql
node_processes_pids{instance="$node",job="$job"}   # Number of PIDs
node_processes_max_processes{instance="$node",job="$job"}   # PIDs limit
```

**Threads Number and Limit** (`short`)

```promql
node_processes_threads{instance="$node",job="$job"}   # Allocated threads
node_processes_max_threads{instance="$node",job="$job"}   # Threads limit
```

</details>

## 8. System Misc

Системная мелочь: context switches, load average, частоты CPU, таймслайсы планировщика, IRQ по типам, entropy.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Context Switches / Interrupts** | timeseries | Context switches и аппаратные прерывания в секунду. |
| **System Load** | timeseries | Load average 1/5/15 минут и число ядер для сравнения. |
| **CPU Frequency Scaling** | timeseries | Частоты CPU по ядрам и разрешённые min/max. |
| **CPU Schedule Timeslices** | timeseries | Таймслайсы планировщика в секунду по ядрам. |
| **IRQ Detail** | timeseries | Детализация IRQ по типу и устройству; нужен collector.interrupts. |
| **Entropy** | timeseries | Entropy: доступные биты и размер пула. |

<details><summary>PromQL этого блока</summary>

**Context Switches / Interrupts** (`ops`)

```promql
rate(node_context_switches_total{instance="$node",job="$job"}[$__rate_interval])   # Context switches
rate(node_intr_total{instance="$node",job="$job"}[$__rate_interval])   # Interrupts
```

**System Load** (`short`)

```promql
node_load1{instance="$node",job="$job"}   # Load 1m
node_load5{instance="$node",job="$job"}   # Load 5m
node_load15{instance="$node",job="$job"}   # Load 15m
count(count(node_cpu_seconds_total{instance="$node",job="$job"}) by (cpu))   # CPU Core Count
```

**CPU Frequency Scaling** (`hertz`)

```promql
node_cpu_scaling_frequency_hertz{instance="$node",job="$job"}   # CPU {{ cpu }}
avg(node_cpu_scaling_frequency_max_hertz{instance="$node",job="$job"})   # Max
avg(node_cpu_scaling_frequency_min_hertz{instance="$node",job="$job"})   # Min
```

**CPU Schedule Timeslices** (`ops`)

```promql
rate(node_schedstat_timeslices_total{instance="$node",job="$job"}[$__rate_interval])   # CPU {{ cpu }}
```

**IRQ Detail** (`ops`)

```promql
rate(node_interrupts_total{instance="$node",job="$job"}[$__rate_interval])   # {{ type }} - {{ info }}
```

**Entropy** (`decbits`)

```promql
node_entropy_available_bits{instance="$node",job="$job"}   # Entropy available
node_entropy_pool_size_bits{instance="$node",job="$job"}   # Entropy pool max
```

</details>

## 9. Hardware Misc

Железо: температуры сенсоров, кулеры, статус питания, обороты вентиляторов.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Hardware Temperature Monitor** | timeseries | Температуры сенсоров hwmon и критические пороги. |
| **Cooling Device Utilization** | timeseries | Загрузка кулеров (fan/throttle) относительно максимума, %. |
| **Power Supply** | timeseries | Онлайн-статус блоков питания (1 = активен). |
| **Hardware Fan Speed** | timeseries | Обороты вентиляторов (RPM) из hwmon. |

<details><summary>PromQL этого блока</summary>

**Hardware Temperature Monitor** (`celsius`)

```promql
node_hwmon_temp_celsius{instance="$node",job="$job"} * on(chip) group_left(chip_name) node_hwmon_chip_names{instance="$node",job="$job"}   # {{ chip_name }} {{ sensor }}
node_hwmon_temp_crit_celsius{instance="$node",job="$job"} * on(chip) group_left(chip_name) node_hwmon_chip_names{instance="$node",job="$job"}   # {{ chip_name }} {{ sensor }} Critical
```

**Cooling Device Utilization** (`percent`)

```promql
(node_cooling_device_max_state{instance="$node",job="$job"} > bool 0) * (100 * node_cooling_device_cur_state{instance="$node",job="$job"} / node_cooling_device_max_state{instance="$node",job="$job"})   # {{name}} - {{type}}
```

**Power Supply** (`bool_yes_no`)

```promql
node_power_supply_online{instance="$node",job="$job"}   # {{ power_supply }} online
```

**Hardware Fan Speed** (`rotrpm`)

```promql
node_hwmon_fan_rpm{instance="$node",job="$job"} * on(chip) group_left(chip_name) node_hwmon_chip_names{instance="$node",job="$job"}   # {{ chip_name }} {{ sensor }}
```

</details>

## 10. Systemd

systemd: состояние юнитов и сокеты (текущие/принятые/отказанные соединения).

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Systemd Units State** | timeseries | Число systemd-юнитов по состояниям (active/failed/…). |
| **Systemd Sockets Current** | timeseries | Текущие соединения по systemd-сокетам. |
| **Systemd Sockets Accepted** | timeseries | Принятые соединения по systemd-сокетам в секунду. |
| **Systemd Sockets Refused** | timeseries | Отказы соединений по systemd-сокетам в секунду. |

<details><summary>PromQL этого блока</summary>

**Systemd Units State** (`short`)

```promql
node_systemd_units{instance="$node",job="$job",state="activating"}   # Activating
node_systemd_units{instance="$node",job="$job",state="active"}   # Active
node_systemd_units{instance="$node",job="$job",state="deactivating"}   # Deactivating
node_systemd_units{instance="$node",job="$job",state="failed"}   # Failed
node_systemd_units{instance="$node",job="$job",state="inactive"}   # Inactive
```

**Systemd Sockets Current** (`short`)

```promql
node_systemd_socket_current_connections{instance="$node",job="$job"}   # {{ name }}
```

**Systemd Sockets Accepted** (`eps`)

```promql
rate(node_systemd_socket_accepted_connections_total{instance="$node",job="$job"}[$__rate_interval])   # {{ name }}
```

**Systemd Sockets Refused** (`eps`)

```promql
rate(node_systemd_socket_refused_connections_total{instance="$node",job="$job"}[$__rate_interval])   # {{ name }}
```

</details>

## 11. Storage Disk

Диск: IOPS, байты/с, средняя задержка, очереди, merged-запросы, занятость, TRIM/flush.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Disk Read/Write IOps** | timeseries | IOPS диска по устройствам (read/write после merge). |
| **Disk Read/Write Data** | timeseries | Байты чтения/записи с диска в секунду. |
| **Disk Average Wait Time** | timeseries | Среднее время обслуживания запроса диском (очередь + сервис), с. |
| **Average Queue Size** | timeseries | Средняя длина очереди запросов к диску. |
| **Disk R/W Merged** | timeseries | Слитые (merged) запросы чтения/записи в секунду. |
| **Time Spent Doing I/Os** | timeseries | Время, которое диск тратил на IO: general, discard/TRIM, flush кеша. |
| **Disk Ops Discards / Flush** | timeseries | Операции TRIM и flush в секунду. |
| **Disk Sectors Discarded Successfully** | timeseries | Секторы, успешно сброшенные (TRIM) в секунду. |
| **Instantaneous Queue Size** | timeseries | Мгновенное число запросов в очереди диска. |

<details><summary>PromQL этого блока</summary>

**Disk Read/Write IOps** (`iops`)

```promql
rate(node_disk_reads_completed_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Read
rate(node_disk_writes_completed_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Write
```

**Disk Read/Write Data** (`Bps`)

```promql
rate(node_disk_read_bytes_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Read
rate(node_disk_written_bytes_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Write
```

**Disk Average Wait Time** (`s`)

```promql
(rate(node_disk_reads_completed_total{instance="$node",job="$job"}[$__rate_interval]) > bool 0) * (rate(node_disk_read_time_seconds_total{instance="$node",job="$job"}[$__rate_interval]) / rate(node_disk_reads_completed_total{instance="$node",job="$job"}[$__rate_interval]))   # {{device}} - Read
(rate(node_disk_writes_completed_total{instance="$node",job="$job"}[$__rate_interval]) > bool 0) * (rate(node_disk_write_time_seconds_total{instance="$node",job="$job"}[$__rate_interval]) / rate(node_disk_writes_completed_total{instance="$node",job="$job"}[$__rate_interval]))   # {{device}} - Write
```

**Average Queue Size** (`none`)

```promql
rate(node_disk_io_time_weighted_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}}
```

**Disk R/W Merged** (`iops`)

```promql
rate(node_disk_reads_merged_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Read
rate(node_disk_writes_merged_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Write
```

**Time Spent Doing I/Os** (`percentunit`)

```promql
rate(node_disk_io_time_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - General IO
rate(node_disk_discard_time_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Discard/TRIM
rate(node_disk_flush_requests_time_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Flush (write cache)
```

**Disk Ops Discards / Flush** (`ops`)

```promql
rate(node_disk_discards_completed_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Discards completed
rate(node_disk_discards_merged_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Discards merged
rate(node_disk_flush_requests_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Flush
```

**Disk Sectors Discarded Successfully** (`short`)

```promql
rate(node_disk_discarded_sectors_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}}
```

**Instantaneous Queue Size** (`none`)

```promql
node_disk_io_now{instance="$node",job="$job"}   # {{device}}
```

</details>

## 12. Storage Filesystem

Файловые системы: file descriptors, свободные inodes, read-only/ошибки, ёмкость inodes.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **File Descriptor** | timeseries | File descriptors: занятые против максимального лимита. |
| **File Nodes Free** | timeseries | Свободные inodes по ФС (мало — файлы не создать даже при свободном месте). |
| **Filesystem in ReadOnly / Error** | timeseries | ФС в read-only и ошибки устройства (1 = проблема). |
| **File Nodes Size** | timeseries | Всего inodes по ФС. |

<details><summary>PromQL этого блока</summary>

**File Descriptor** (`short`)

```promql
node_filefd_maximum{instance="$node",job="$job"}   # Max open files
node_filefd_allocated{instance="$node",job="$job"}   # Open files
```

**File Nodes Free** (`short`)

```promql
node_filesystem_files_free{instance="$node",job="$job",device!~'rootfs'}   # {{mountpoint}}
```

**Filesystem in ReadOnly / Error** (`bool_yes_no`)

```promql
node_filesystem_readonly{instance="$node",job="$job",device!~'rootfs'}   # {{mountpoint}} - ReadOnly
node_filesystem_device_error{instance="$node",job="$job",device!~'rootfs',fstype!~'tmpfs'}   # {{mountpoint}} - Device error
```

**File Nodes Size** (`short`)

```promql
node_filesystem_files{instance="$node",job="$job",device!~'rootfs'}   # {{mountpoint}}
```

</details>

## 13. Network Traffic

Сеть по интерфейсам: пакеты, ошибки, дропы, compressed/multicast/frame/fifo/collision, ARP, conntrack, статус линка, скорость, MTU.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Network Traffic by Packets** | timeseries | Пакеты rx/tx в секунду по интерфейсам. |
| **Network Traffic Errors** | timeseries | Ошибки пакетов rx/tx в секунду. |
| **Network Traffic Drop** | timeseries | Дропы пакетов rx/tx в секунду. |
| **Network Traffic Compressed** | timeseries | Сжатые пакеты rx/tx (PPP/SLIP и подобные). |
| **Network Traffic Multicast** | timeseries | Входящий multicast в секунду. |
| **Network Traffic NoHandler** | timeseries | Пакеты без обработчика протокола в секунду. |
| **Network Traffic Frame** | timeseries | Ошибки кадров (frame) на приёме. |
| **Network Traffic Fifo** | timeseries | Переполнения FIFO-буферов rx/tx. |
| **Network Traffic Collision** | timeseries | Коллизии при передаче (half-duplex/legacy). |
| **Network Traffic Carrier Errors** | timeseries | Carrier-ошибки передачи (кабель/duplex). |
| **ARP Entries** | timeseries | Число ARP-записей по интерфейсам. |
| **NF Conntrack** | timeseries | NF conntrack: занятые записи и лимит. |
| **Network Operational Status** | timeseries | Статус линка: up/down (carrier) по интерфейсам. |
| **Speed** | bargauge | Максимальная скорость интерфейса в бит/с (паспортная, не текущая). |
| **MTU** | bargauge | MTU интерфейсов. |

<details><summary>PromQL этого блока</summary>

**Network Traffic by Packets** (`pps`)

```promql
rate(node_network_receive_packets_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
rate(node_network_transmit_packets_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**Network Traffic Errors** (`pps`)

```promql
rate(node_network_receive_errs_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
rate(node_network_transmit_errs_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**Network Traffic Drop** (`pps`)

```promql
rate(node_network_receive_drop_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
rate(node_network_transmit_drop_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**Network Traffic Compressed** (`pps`)

```promql
rate(node_network_receive_compressed_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
rate(node_network_transmit_compressed_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**Network Traffic Multicast** (`pps`)

```promql
rate(node_network_receive_multicast_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
```

**Network Traffic NoHandler** (`pps`)

```promql
rate(node_network_receive_nohandler_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
```

**Network Traffic Frame** (`pps`)

```promql
rate(node_network_receive_frame_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
```

**Network Traffic Fifo** (`pps`)

```promql
rate(node_network_receive_fifo_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Rx in
rate(node_network_transmit_fifo_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**Network Traffic Collision** (`pps`)

```promql
rate(node_network_transmit_colls_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**Network Traffic Carrier Errors** (`pps`)

```promql
rate(node_network_transmit_carrier_total{instance="$node",job="$job"}[$__rate_interval])   # {{device}} - Tx out
```

**ARP Entries** (`short`)

```promql
node_arp_entries{instance="$node",job="$job"}   # {{ device }} ARP Table
```

**NF Conntrack** (`short`)

```promql
node_nf_conntrack_entries{instance="$node",job="$job"}   # NF conntrack entries
node_nf_conntrack_entries_limit{instance="$node",job="$job"}   # NF conntrack limit
```

**Network Operational Status** (`bool_yes_no`)

```promql
node_network_carrier{instance="$node",job="$job"}   # {{device}} - Physical link
```

**Speed** (`bps`)

```promql
node_network_speed_bytes{instance="$node",job="$job"} * 8   # {{ device }}
```

**MTU** (`none`)

```promql
node_network_mtu_bytes{instance="$node",job="$job"}   # {{ device }}
```

</details>

## 14. Network Sockstat

Сокеты: TCP/UDP/FRAG/RAW, память сокетов, softnet (processed/dropped/squeezed/RPS).

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Sockstat TCP** | timeseries | TCP-сокеты: allocated, in-use, orphan, TIME_WAIT. |
| **Sockstat UDP** | timeseries | UDP и UDPLite сокеты in-use. |
| **Sockstat Used** | timeseries | Всего используемых сокетов всех протоколов. |
| **Sockstat FRAG / RAW** | timeseries | FRAG и RAW сокеты in-use. |
| **Sockstat Memory Size** | timeseries | Память ядра под TCP/UDP/фрагментацию. |
| **Sockstat Average Socket Memory** | timeseries | Средняя память на один TCP/UDP сокет (для тюнинга буферов). |
| **TCP/UDP Kernel Buffer Memory Pages** | timeseries | Память TCP/UDP сокетов в страницах. |
| **Softnet Packets** | timeseries | Softnet: обработано и дропнуто пакетов по CPU. |
| **Softnet Out of Quota** | timeseries | Softnet: сколько раз не успели разобрать очередь (times squeezed). |
| **Softnet RPS** | timeseries | RPS: пакеты, обработанные/дропнутые по CPU. |

<details><summary>PromQL этого блока</summary>

**Sockstat TCP** (`short`)

```promql
node_sockstat_TCP_alloc{instance="$node",job="$job"}   # Allocated Sockets
node_sockstat_TCP_inuse{instance="$node",job="$job"}   # In-Use Sockets
node_sockstat_TCP_orphan{instance="$node",job="$job"}   # Orphaned Sockets
node_sockstat_TCP_tw{instance="$node",job="$job"}   # TIME_WAIT Sockets
```

**Sockstat UDP** (`short`)

```promql
node_sockstat_UDPLITE_inuse{instance="$node",job="$job"}   # UDPLite - In-Use Sockets
node_sockstat_UDP_inuse{instance="$node",job="$job"}   # UDP - In-Use Sockets
```

**Sockstat Used** (`short`)

```promql
node_sockstat_sockets_used{instance="$node",job="$job"}   # Total sockets
```

**Sockstat FRAG / RAW** (`short`)

```promql
node_sockstat_FRAG_inuse{instance="$node",job="$job"}   # FRAG - In-Use Sockets
node_sockstat_RAW_inuse{instance="$node",job="$job"}   # RAW - In-Use Sockets
```

**Sockstat Memory Size** (`bytes`)

```promql
node_sockstat_TCP_mem_bytes{instance="$node",job="$job"}   # TCP
node_sockstat_UDP_mem_bytes{instance="$node",job="$job"}   # UDP
node_sockstat_FRAG_memory{instance="$node",job="$job"}   # Fragmentation
```

**Sockstat Average Socket Memory** (`bytes`)

```promql
(node_sockstat_TCP_inuse{instance="$node",job="$job"} > bool 0) * (node_sockstat_TCP_mem_bytes{instance="$node",job="$job"} / node_sockstat_TCP_inuse{instance="$node",job="$job"})   # TCP
(node_sockstat_UDP_inuse{instance="$node",job="$job"} > bool 0) * (node_sockstat_UDP_mem_bytes{instance="$node",job="$job"} / node_sockstat_UDP_inuse{instance="$node",job="$job"})   # UDP
```

**TCP/UDP Kernel Buffer Memory Pages** (`short`)

```promql
node_sockstat_TCP_mem{instance="$node",job="$job"}   # TCP
node_sockstat_UDP_mem{instance="$node",job="$job"}   # UDP
```

**Softnet Packets** (`pps`)

```promql
rate(node_softnet_processed_total{instance="$node",job="$job"}[$__rate_interval])   # CPU {{cpu}} - Processed
rate(node_softnet_dropped_total{instance="$node",job="$job"}[$__rate_interval])   # CPU {{cpu}} - Dropped
```

**Softnet Out of Quota** (`eps`)

```promql
rate(node_softnet_times_squeezed_total{instance="$node",job="$job"}[$__rate_interval])   # CPU {{cpu}} - Times Squeezed
```

**Softnet RPS** (`pps`)

```promql
rate(node_softnet_received_rps_total{instance="$node",job="$job"}[$__rate_interval])   # CPU {{cpu}} - Processed
rate(node_softnet_flow_limit_count_total{instance="$node",job="$job"}[$__rate_interval])   # CPU {{cpu}} - Dropped
```

</details>

## 15. Network Netstat

Сетевые счётчики /proc/net/netstat: объёмы и ошибки IP/TCP/UDP/ICMP, состояния TCP-соединений и очереди.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Netstat IP In / Out Octets** | timeseries | IP-октеты rx/tx в секунду (/proc/net/netstat). |
| **TCP In / Out** | timeseries | TCP-сегменты rx/tx в секунду. |
| **UDP In / Out** | timeseries | UDP-датаграммы rx/tx в секунду. |
| **ICMP In / Out** | timeseries | ICMP-сообщения rx/tx в секунду. |
| **TCP Errors** | timeseries | TCP-ошибки: переполнения listen, дропы, ретрансмиты, RST, таймауты. |
| **UDP Errors** | timeseries | UDP-ошибки: нет слушателя, переполнение буферов rx/tx. |
| **ICMP Errors** | timeseries | Входящие ICMP-ошибки в секунду. |
| **TCP SynCookie** | timeseries | SYN cookies: отправлено/проверено/провалено (защита от SYN-flood). |
| **TCP Connections** | timeseries | Текущие TCP-соединения и максимальный лимит. |
| **UDP Queue** | timeseries | Очереди UDP rx/tx. |
| **TCP Direct Transition** | timeseries | Открытия TCP: активные (исходящие) и пассивные (входящие) в секунду. |
| **TCP Stat Persistent** | timeseries | TCP-сокеты в устойчивых состояниях: established, fin_wait2, listen, time_wait, close_wait. |
| **TCP Stat Transient** | timeseries | TCP-сокеты в переходных состояниях: syn_sent, syn_recv, fin_wait1, close, last_ack, closing. |
| **TCP Socket Queue** | timeseries | Очереди TCP-сокета: rx_queued (приложение не читает) и tx_queued (не отправляется). |

<details><summary>PromQL этого блока</summary>

**Netstat IP In / Out Octets** (`Bps`)

```promql
rate(node_netstat_IpExt_InOctets{instance="$node",job="$job"}[$__rate_interval])   # IP Rx in
rate(node_netstat_IpExt_OutOctets{instance="$node",job="$job"}[$__rate_interval])   # IP Tx out
```

**TCP In / Out** (`pps`)

```promql
rate(node_netstat_Tcp_InSegs{instance="$node",job="$job"}[$__rate_interval])   # TCP Rx in
rate(node_netstat_Tcp_OutSegs{instance="$node",job="$job"}[$__rate_interval])   # TCP Tx out
```

**UDP In / Out** (`pps`)

```promql
rate(node_netstat_Udp_InDatagrams{instance="$node",job="$job"}[$__rate_interval])   # UDP Rx in
rate(node_netstat_Udp_OutDatagrams{instance="$node",job="$job"}[$__rate_interval])   # UDP Tx out
```

**ICMP In / Out** (`pps`)

```promql
rate(node_netstat_Icmp_InMsgs{instance="$node",job="$job"}[$__rate_interval])   # ICMP Rx in
rate(node_netstat_Icmp_OutMsgs{instance="$node",job="$job"}[$__rate_interval])   # ICMP Tx out
```

**TCP Errors** (`pps`)

```promql
rate(node_netstat_TcpExt_ListenOverflows{instance="$node",job="$job"}[$__rate_interval])   # Listen Overflows
rate(node_netstat_TcpExt_ListenDrops{instance="$node",job="$job"}[$__rate_interval])   # Listen Drops
rate(node_netstat_TcpExt_TCPSynRetrans{instance="$node",job="$job"}[$__rate_interval])   # SYN Retransmits
rate(node_netstat_Tcp_RetransSegs{instance="$node",job="$job"}[$__rate_interval])   # Segment Retransmits
rate(node_netstat_Tcp_InErrs{instance="$node",job="$job"}[$__rate_interval])   # Receive Errors
rate(node_netstat_Tcp_OutRsts{instance="$node",job="$job"}[$__rate_interval])   # RST Sent
rate(node_netstat_TcpExt_TCPRcvQDrop{instance="$node",job="$job"}[$__rate_interval])   # Receive Queue Drops
rate(node_netstat_TcpExt_TCPOFOQueue{instance="$node",job="$job"}[$__rate_interval])   # Out-of-order Queued
rate(node_netstat_TcpExt_TCPTimeouts{instance="$node",job="$job"}[$__rate_interval])   # TCP Timeouts
```

**UDP Errors** (`pps`)

```promql
rate(node_netstat_Udp_InErrors{instance="$node",job="$job"}[$__rate_interval])   # UDP Rx in Errors
rate(node_netstat_Udp_NoPorts{instance="$node",job="$job"}[$__rate_interval])   # UDP No Listener
rate(node_netstat_UdpLite_InErrors{instance="$node",job="$job"}[$__rate_interval])   # UDPLite Rx in Errors
rate(node_netstat_Udp_RcvbufErrors{instance="$node",job="$job"}[$__rate_interval])   # UDP Rx in Buffer Errors
rate(node_netstat_Udp_SndbufErrors{instance="$node",job="$job"}[$__rate_interval])   # UDP Tx out Buffer Errors
```

**ICMP Errors** (`pps`)

```promql
rate(node_netstat_Icmp_InErrors{instance="$node",job="$job"}[$__rate_interval])   # ICMP Rx In
```

**TCP SynCookie** (`eps`)

```promql
rate(node_netstat_TcpExt_SyncookiesFailed{instance="$node",job="$job"}[$__rate_interval])   # SYN Cookies Failed
rate(node_netstat_TcpExt_SyncookiesRecv{instance="$node",job="$job"}[$__rate_interval])   # SYN Cookies Validated
rate(node_netstat_TcpExt_SyncookiesSent{instance="$node",job="$job"}[$__rate_interval])   # SYN Cookies Sent
```

**TCP Connections** (`short`)

```promql
node_netstat_Tcp_CurrEstab{instance="$node",job="$job"}   # Current Connections
node_netstat_Tcp_MaxConn{instance="$node",job="$job"}   # Max Connections
```

**UDP Queue** (`short`)

```promql
node_udp_queues{instance="$node",job="$job",ip="v4",queue="rx"}   # UDP Rx in Queue
node_udp_queues{instance="$node",job="$job",ip="v4",queue="tx"}   # UDP Tx out Queue
```

**TCP Direct Transition** (`eps`)

```promql
rate(node_netstat_Tcp_ActiveOpens{instance="$node",job="$job"}[$__rate_interval])   # Active Opens
rate(node_netstat_Tcp_PassiveOpens{instance="$node",job="$job"}[$__rate_interval])   # Passive Opens
```

**TCP Stat Persistent** (`short`)

```promql
node_tcp_connection_states{state="established",instance="$node",job="$job"}   # Established
node_tcp_connection_states{state="fin_wait2",instance="$node",job="$job"}   # FIN_WAIT2
node_tcp_connection_states{state="listen",instance="$node",job="$job"}   # Listen
node_tcp_connection_states{state="time_wait",instance="$node",job="$job"}   # TIME_WAIT
node_tcp_connection_states{state="close_wait", instance="$node", job="$job"}   # CLOSE_WAIT
```

**TCP Stat Transient** (`short`)

```promql
node_tcp_connection_states{state="syn_sent",instance="$node",job="$job"}   # SYN_SENT
node_tcp_connection_states{state="syn_recv",instance="$node",job="$job"}   # SYN_RECV
node_tcp_connection_states{state="fin_wait1",instance="$node",job="$job"}   # FIN_WAIT1
node_tcp_connection_states{state="close",instance="$node",job="$job"}   # CLOSE
node_tcp_connection_states{state="last_ack",instance="$node",job="$job"}   # LAST_ACK
node_tcp_connection_states{state="closing",instance="$node",job="$job"}   # CLOSING
```

**TCP Socket Queue** (`bytes`)

```promql
node_tcp_connection_states{state="rx_queued_bytes",instance="$node",job="$job"}   # RX Queued (waiting to be read)
node_tcp_connection_states{state="tx_queued_bytes",instance="$node",job="$job"}   # TX Queued (waiting to be sent)
```

</details>

## 16. Node Exporter

Здоровье самого node_exporter: время скрейпа по коллекторам, CPU/память/FD процесса, успешность коллекторов.

_Свёрнута по умолчанию._

| Панель | Тип | Что показывает / делает |
|---|---|---|
| **Node Exporter Scrape Time** | timeseries | Время скрейпа по каждому коллектору node_exporter. |
| **Exporter Process CPU Usage** | timeseries | CPU, потребляемый процессом node_exporter (user+system). |
| **Exporter Processes Memory** | timeseries | Память процесса экспортёра: virtual и лимит. |
| **Exporter File Descriptor Usage** | timeseries | File descriptors процесса экспортёра: занятые и лимит. |
| **Node Exporter Scrape** | bargauge | Успешность коллекторов node_exporter (1 = ок) и textfile-ошибка. |

<details><summary>PromQL этого блока</summary>

**Node Exporter Scrape Time** (`s`)

```promql
node_scrape_collector_duration_seconds{instance="$node",job="$job"}   # {{collector}}
```

**Exporter Process CPU Usage** (`percentunit`)

```promql
rate(process_cpu_seconds_total{instance="$node",job="$job"}[$__rate_interval])   # Process CPU Usage
```

**Exporter Processes Memory** (`bytes`)

```promql
process_virtual_memory_bytes{instance="$node",job="$job"}   # Virtual Memory
process_virtual_memory_max_bytes{instance="$node",job="$job"}   # Virtual Memory Limit
```

**Exporter File Descriptor Usage** (`short`)

```promql
process_max_fds{instance="$node",job="$job"}   # Maximum open file descriptors
process_open_fds{instance="$node",job="$job"}   # Open file descriptors
```

**Node Exporter Scrape** (`bool`)

```promql
node_scrape_collector_success{instance="$node",job="$job"}   # {{collector}}
1 - node_textfile_scrape_error{instance="$node",job="$job"}   # textfile
```

</details>

