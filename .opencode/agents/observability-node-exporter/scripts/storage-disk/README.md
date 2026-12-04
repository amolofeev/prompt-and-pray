---
disabled: true
---

# Storage Disk

Строка 11 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`disk-read-write-iops.sh`](disk-read-write-iops.sh) | Disk Read/Write IOps | iops | {{device}} - Read, {{device}} - Write |
| [`disk-read-write-data.sh`](disk-read-write-data.sh) | Disk Read/Write Data | Bps | {{device}} - Read, {{device}} - Write |
| [`disk-average-wait-time.sh`](disk-average-wait-time.sh) | Disk Average Wait Time | s | {{device}} - Read, {{device}} - Write |
| [`average-queue-size.sh`](average-queue-size.sh) | Average Queue Size | none | {{device}} |
| [`disk-r-w-merged.sh`](disk-r-w-merged.sh) | Disk R/W Merged | iops | {{device}} - Read, {{device}} - Write |
| [`time-spent-doing-i-os.sh`](time-spent-doing-i-os.sh) | Time Spent Doing I/Os | percentunit | {{device}} - General IO, {{device}} - Discard/TRIM, {{device}} - Flush (write cache) |
| [`disk-ops-discards-flush.sh`](disk-ops-discards-flush.sh) | Disk Ops Discards / Flush | ops | {{device}} - Discards completed, {{device}} - Discards merged, {{device}} - Flush |
| [`disk-sectors-discarded-successfully.sh`](disk-sectors-discarded-successfully.sh) | Disk Sectors Discarded Successfully | short | {{device}} |
| [`instantaneous-queue-size.sh`](instantaneous-queue-size.sh) | Instantaneous Queue Size | none | {{device}} |

### disk-read-write-iops.sh — Disk Read/Write IOps

IOPS диска по устройствам (read/write после merge).

- **Единица:** `iops`
- **Серии:** {{device}} - Read, {{device}} - Write
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-read-write-iops.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-read-write-data.sh — Disk Read/Write Data

Байты чтения/записи с диска в секунду.

- **Единица:** `Bps`
- **Серии:** {{device}} - Read, {{device}} - Write
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-read-write-data.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-average-wait-time.sh — Disk Average Wait Time

Среднее время обслуживания запроса диском (очередь + сервис), с.

- **Единица:** `s`
- **Серии:** {{device}} - Read, {{device}} - Write
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-average-wait-time.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### average-queue-size.sh — Average Queue Size

Средняя длина очереди запросов к диску.

- **Единица:** `none`
- **Серии:** {{device}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/average-queue-size.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-r-w-merged.sh — Disk R/W Merged

Слитые (merged) запросы чтения/записи в секунду.

- **Единица:** `iops`
- **Серии:** {{device}} - Read, {{device}} - Write
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-r-w-merged.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### time-spent-doing-i-os.sh — Time Spent Doing I/Os

Время, которое диск тратил на IO: general, discard/TRIM, flush кеша.

- **Единица:** `percentunit`
- **Серии:** {{device}} - General IO, {{device}} - Discard/TRIM, {{device}} - Flush (write cache)
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/time-spent-doing-i-os.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-ops-discards-flush.sh — Disk Ops Discards / Flush

Операции TRIM и flush в секунду.

- **Единица:** `ops`
- **Серии:** {{device}} - Discards completed, {{device}} - Discards merged, {{device}} - Flush
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-ops-discards-flush.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-sectors-discarded-successfully.sh — Disk Sectors Discarded Successfully

Секторы, успешно сброшенные (TRIM) в секунду.

- **Единица:** `short`
- **Серии:** {{device}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-sectors-discarded-successfully.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### instantaneous-queue-size.sh — Instantaneous Queue Size

Мгновенное число запросов в очереди диска.

- **Единица:** `none`
- **Серии:** {{device}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/storage-disk/instantaneous-queue-size.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
