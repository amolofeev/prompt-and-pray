---
disabled: true
---

# Storage Filesystem

Строка 12 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`file-descriptor.sh`](file-descriptor.sh) | File Descriptor | short | Max open files, Open files |
| [`file-nodes-free.sh`](file-nodes-free.sh) | File Nodes Free | short | {{mountpoint}} |
| [`filesystem-in-readonly-error.sh`](filesystem-in-readonly-error.sh) | Filesystem in ReadOnly / Error | bool_yes_no | {{mountpoint}} - ReadOnly, {{mountpoint}} - Device error |
| [`file-nodes-size.sh`](file-nodes-size.sh) | File Nodes Size | short | {{mountpoint}} |

### file-descriptor.sh — File Descriptor

File descriptors: занятые против максимального лимита.

- **Единица:** `short`
- **Серии:** Max open files, Open files
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/storage-filesystem/file-descriptor.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### file-nodes-free.sh — File Nodes Free

Свободные inodes по ФС (мало — файлы не создать даже при свободном месте).

- **Единица:** `short`
- **Серии:** {{mountpoint}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/storage-filesystem/file-nodes-free.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### filesystem-in-readonly-error.sh — Filesystem in ReadOnly / Error

ФС в read-only и ошибки устройства (1 = проблема).

- **Единица:** `bool_yes_no`
- **Серии:** {{mountpoint}} - ReadOnly, {{mountpoint}} - Device error
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/storage-filesystem/filesystem-in-readonly-error.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### file-nodes-size.sh — File Nodes Size

Всего inodes по ФС.

- **Единица:** `short`
- **Серии:** {{mountpoint}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/storage-filesystem/file-nodes-size.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
