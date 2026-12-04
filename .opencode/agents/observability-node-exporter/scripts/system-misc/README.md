---
disabled: true
---

# System Misc

Строка 8 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`context-switches-interrupts.sh`](context-switches-interrupts.sh) | Context Switches / Interrupts | ops | Context switches, Interrupts |
| [`system-load.sh`](system-load.sh) | System Load | short | Load 1m, Load 5m, Load 15m, CPU Core Count |
| [`cpu-frequency-scaling.sh`](cpu-frequency-scaling.sh) | CPU Frequency Scaling | hertz | CPU {{ cpu }}, Max, Min |
| [`cpu-schedule-timeslices.sh`](cpu-schedule-timeslices.sh) | CPU Schedule Timeslices | ops | CPU {{ cpu }} |
| [`irq-detail.sh`](irq-detail.sh) | IRQ Detail | ops | {{ type }} - {{ info }} |
| [`entropy.sh`](entropy.sh) | Entropy | decbits | Entropy available, Entropy pool max |

### context-switches-interrupts.sh — Context Switches / Interrupts

Context switches и аппаратные прерывания в секунду.

- **Единица:** `ops`
- **Серии:** Context switches, Interrupts
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-misc/context-switches-interrupts.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### system-load.sh — System Load

Load average 1/5/15 минут и число ядер для сравнения.

- **Единица:** `short`
- **Серии:** Load 1m, Load 5m, Load 15m, CPU Core Count
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/system-misc/system-load.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### cpu-frequency-scaling.sh — CPU Frequency Scaling

Частоты CPU по ядрам и разрешённые min/max.

- **Единица:** `hertz`
- **Серии:** CPU {{ cpu }}, Max, Min
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/system-misc/cpu-frequency-scaling.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### cpu-schedule-timeslices.sh — CPU Schedule Timeslices

Таймслайсы планировщика в секунду по ядрам.

- **Единица:** `ops`
- **Серии:** CPU {{ cpu }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/system-misc/cpu-schedule-timeslices.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### irq-detail.sh — IRQ Detail

Детализация IRQ по типу и устройству; нужен collector.interrupts.

- **Единица:** `ops`
- **Серии:** {{ type }} - {{ info }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/system-misc/irq-detail.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### entropy.sh — Entropy

Entropy: доступные биты и размер пула.

- **Единица:** `decbits`
- **Серии:** Entropy available, Entropy pool max
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-misc/entropy.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
