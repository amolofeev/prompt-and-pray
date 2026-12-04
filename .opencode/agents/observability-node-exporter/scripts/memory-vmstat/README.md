---
disabled: true
---

# Memory Vmstat

Строка 5 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`memory-pages-in-out.sh`](memory-pages-in-out.sh) | Memory Pages In / Out | ops | Pagesin - Page in ops, Pagesout - Page out ops |
| [`memory-pages-swap-in-out.sh`](memory-pages-swap-in-out.sh) | Memory Pages Swap In / Out | ops | Pswpin - Pages swapped in, Pswpout - Pages swapped out |
| [`memory-page-faults.sh`](memory-page-faults.sh) | Memory Page Faults | ops | Pgfault - Page major and minor fault ops, Pgmajfault - Major page fault ops, Pgminfault - Minor page fault ops |
| [`oom-killer.sh`](oom-killer.sh) | OOM Killer | ops | OOM Kills |

### memory-pages-in-out.sh — Memory Pages In / Out

Page in/out: скорость чтения/записи страниц с диска (/proc/vmstat).

- **Единица:** `ops`
- **Серии:** Pagesin - Page in ops, Pagesout - Page out ops
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-vmstat/memory-pages-in-out.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-pages-swap-in-out.sh — Memory Pages Swap In / Out

Swap in/out: скорость подкачки страниц.

- **Единица:** `ops`
- **Серии:** Pswpin - Pages swapped in, Pswpout - Pages swapped out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/memory-vmstat/memory-pages-swap-in-out.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-page-faults.sh — Memory Page Faults

Page faults: всего, major (с диска) и minor (без диска) в секунду.

- **Единица:** `ops`
- **Серии:** Pgfault - Page major and minor fault ops, Pgmajfault - Major page fault ops, Pgminfault - Minor page fault ops
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/memory-vmstat/memory-page-faults.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### oom-killer.sh — OOM Killer

OOM-killer: скорость убийств процессов из-за нехватки памяти (норма 0).

- **Единица:** `ops`
- **Серии:** OOM Kills
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/memory-vmstat/oom-killer.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
