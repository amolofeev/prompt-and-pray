---
disabled: true
---

# Node Exporter

Строка 16 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`node-exporter-scrape-time.sh`](node-exporter-scrape-time.sh) | Node Exporter Scrape Time | s | {{collector}} |
| [`exporter-process-cpu-usage.sh`](exporter-process-cpu-usage.sh) | Exporter Process CPU Usage | percentunit | Process CPU Usage |
| [`exporter-processes-memory.sh`](exporter-processes-memory.sh) | Exporter Processes Memory | bytes | Virtual Memory, Virtual Memory Limit |
| [`exporter-file-descriptor-usage.sh`](exporter-file-descriptor-usage.sh) | Exporter File Descriptor Usage | short | Maximum open file descriptors, Open file descriptors |
| [`node-exporter-scrape.sh`](node-exporter-scrape.sh) | Node Exporter Scrape | bool | {{collector}}, textfile |

### node-exporter-scrape-time.sh — Node Exporter Scrape Time

Время скрейпа по каждому коллектору node_exporter.

- **Единица:** `s`
- **Серии:** {{collector}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/node-exporter/node-exporter-scrape-time.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### exporter-process-cpu-usage.sh — Exporter Process CPU Usage

CPU, потребляемый процессом node_exporter (user+system).

- **Единица:** `percentunit`
- **Серии:** Process CPU Usage
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/node-exporter/exporter-process-cpu-usage.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### exporter-processes-memory.sh — Exporter Processes Memory

Память процесса экспортёра: virtual и лимит.

- **Единица:** `bytes`
- **Серии:** Virtual Memory, Virtual Memory Limit
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/node-exporter/exporter-processes-memory.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### exporter-file-descriptor-usage.sh — Exporter File Descriptor Usage

File descriptors процесса экспортёра: занятые и лимит.

- **Единица:** `short`
- **Серии:** Maximum open file descriptors, Open file descriptors
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/node-exporter/exporter-file-descriptor-usage.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### node-exporter-scrape.sh — Node Exporter Scrape

Успешность коллекторов node_exporter (1 = ок) и textfile-ошибка.

- **Единица:** `bool`
- **Серии:** {{collector}}, textfile
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/node-exporter/node-exporter-scrape.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
