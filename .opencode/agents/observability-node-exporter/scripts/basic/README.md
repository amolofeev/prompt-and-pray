---
disabled: true
---

# Basic CPU / Mem / Net / Disk

Строка 2 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`cpu-basic.sh`](cpu-basic.sh) | CPU Basic | percentunit | Busy System, Busy User, Busy Iowait, Busy IRQs, Busy Other, Idle |
| [`memory-basic.sh`](memory-basic.sh) | Memory Basic | bytes | Total, Used, Cache + Buffer, Free, Swap used |
| [`network-traffic-basic.sh`](network-traffic-basic.sh) | Network Traffic Basic | bps | Rx {{device}}, Tx {{device}} |
| [`disk-space-used-basic.sh`](disk-space-used-basic.sh) | Disk Space Used Basic | percent | {{mountpoint}} |

### cpu-basic.sh — CPU Basic

CPU busy vs idle по типам активности: system, user, iowait, IRQ, прочее, idle (доли, а не %).

- **Единица:** `percentunit`
- **Серии:** Busy System, Busy User, Busy Iowait, Busy IRQs, Busy Other, Idle
- **Запросов в панели:** 6

```bash
.opencode/agents/observability-node-exporter/scripts/basic/cpu-basic.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### memory-basic.sh — Memory Basic

Память и swap: total, used, cache+buffer, free, swap used (байты).

- **Единица:** `bytes`
- **Серии:** Total, Used, Cache + Buffer, Free, Swap used
- **Запросов в панели:** 5

```bash
.opencode/agents/observability-node-exporter/scripts/basic/memory-basic.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-basic.sh — Network Traffic Basic

Сетевой трафик по интерфейсам: rx/tx в бит/с.

- **Единица:** `bps`
- **Серии:** Rx {{device}}, Tx {{device}}
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/basic/network-traffic-basic.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### disk-space-used-basic.sh — Disk Space Used Basic

Заполнение каждой ФС в % по mountpoint.

- **Единица:** `percent`
- **Серии:** {{mountpoint}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/basic/disk-space-used-basic.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
