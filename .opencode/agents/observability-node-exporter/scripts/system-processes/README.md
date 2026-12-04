---
disabled: true
---

# System Processes

Строка 7 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`processes-status.sh`](processes-status.sh) | Processes Status | short | Blocked (I/O Wait), Runnable (Ready for CPU) |
| [`processes-detailed-states.sh`](processes-detailed-states.sh) | Processes Detailed States | short | {{ state }} |
| [`processes-forks.sh`](processes-forks.sh) | Processes Forks | ops | Process Forks per second |
| [`cpu-saturation-per-core.sh`](cpu-saturation-per-core.sh) | CPU Saturation per Core | percentunit | CPU {{cpu}} |
| [`pids-number-and-limit.sh`](pids-number-and-limit.sh) | PIDs Number and Limit | short | Number of PIDs, PIDs limit |
| [`threads-number-and-limit.sh`](threads-number-and-limit.sh) | Threads Number and Limit | short | Allocated threads, Threads limit |

### processes-status.sh — Processes Status

Процессы: blocked (ждут IO) и running (готовы к CPU).

- **Единица:** `short`
- **Серии:** Blocked (I/O Wait), Runnable (Ready for CPU)
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-processes/processes-status.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### processes-detailed-states.sh — Processes Detailed States

Процессы по состояниям (running/sleeping/zombie); нужен collector.processes.

- **Единица:** `short`
- **Серии:** {{ state }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/system-processes/processes-detailed-states.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### processes-forks.sh — Processes Forks

Форки: скорость создания процессов в секунду.

- **Единица:** `ops`
- **Серии:** Process Forks per second
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/system-processes/processes-forks.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### cpu-saturation-per-core.sh — CPU Saturation per Core

Насыщение CPU по ядрам: доля ожидания в очереди от (running+waiting).

- **Единица:** `percentunit`
- **Серии:** CPU {{cpu}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/system-processes/cpu-saturation-per-core.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### pids-number-and-limit.sh — PIDs Number and Limit

Занятые PID и максимальный лимит.

- **Единица:** `short`
- **Серии:** Number of PIDs, PIDs limit
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-processes/pids-number-and-limit.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### threads-number-and-limit.sh — Threads Number and Limit

Занятые потоки и максимальный лимит потоков.

- **Единица:** `short`
- **Серии:** Allocated threads, Threads limit
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-processes/threads-number-and-limit.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
