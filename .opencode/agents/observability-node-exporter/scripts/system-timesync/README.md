---
disabled: true
---

# System Timesync

Строка 6 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`time-synchronized-drift.sh`](time-synchronized-drift.sh) | Time Synchronized Drift | s | Estimated error, Offset local vs reference, Maximum error |
| [`time-pll-adjust.sh`](time-pll-adjust.sh) | Time PLL Adjust | short | PLL Time Constant |
| [`time-synchronized-status.sh`](time-synchronized-status.sh) | Time Synchronized Status | short | Sync status (1 = ok), Frequency Adjustment |
| [`pps-frequency-stability.sh`](pps-frequency-stability.sh) | PPS Frequency / Stability | hertz | PPS Frequency Offset, PPS Frequency Stability |
| [`pps-time-accuracy.sh`](pps-time-accuracy.sh) | PPS Time Accuracy | s | PPS Jitter, PPS Shift |
| [`pps-sync-events.sh`](pps-sync-events.sh) | PPS Sync Events | ops | PPS Calibrations/sec, PPS Errors/sec, PPS Stability Exceeded/sec, PPS Jitter Events/sec |

### time-synchronized-drift.sh — Time Synchronized Drift

Дрейф часов: оценённая и максимальная ошибка, смещение относительно эталона.

- **Единица:** `s`
- **Серии:** Estimated error, Offset local vs reference, Maximum error
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/system-timesync/time-synchronized-drift.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### time-pll-adjust.sh — Time PLL Adjust

PLL time constant: скорость/стабильность подстройки часов.

- **Единица:** `short`
- **Серии:** PLL Time Constant
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/system-timesync/time-pll-adjust.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### time-synchronized-status.sh — Time Synchronized Status

Статус синхронизации времени (1 = ок) и коэффициент частотной подстройки.

- **Единица:** `short`
- **Серии:** Sync status (1 = ok), Frequency Adjustment
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-timesync/time-synchronized-status.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### pps-frequency-stability.sh — PPS Frequency / Stability

PPS: частотное смещение и стабильность (джиттер) в Гц.

- **Единица:** `hertz`
- **Серии:** PPS Frequency Offset, PPS Frequency Stability
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-timesync/pps-frequency-stability.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### pps-time-accuracy.sh — PPS Time Accuracy

PPS: джиттер и сдвиг относительно системных часов.

- **Единица:** `s`
- **Серии:** PPS Jitter, PPS Shift
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/system-timesync/pps-time-accuracy.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### pps-sync-events.sh — PPS Sync Events

PPS: события калибровки, ошибок и превышения стабильности в секунду.

- **Единица:** `ops`
- **Серии:** PPS Calibrations/sec, PPS Errors/sec, PPS Stability Exceeded/sec, PPS Jitter Events/sec
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/system-timesync/pps-sync-events.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
