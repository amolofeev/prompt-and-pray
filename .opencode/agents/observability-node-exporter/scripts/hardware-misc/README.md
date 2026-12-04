---
disabled: true
---

# Hardware Misc

Строка 9 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`hardware-temperature-monitor.sh`](hardware-temperature-monitor.sh) | Hardware Temperature Monitor | celsius | {{ chip_name }} {{ sensor }}, {{ chip_name }} {{ sensor }} Critical |
| [`cooling-device-utilization.sh`](cooling-device-utilization.sh) | Cooling Device Utilization | percent | {{name}} - {{type}} |
| [`power-supply.sh`](power-supply.sh) | Power Supply | bool_yes_no | {{ power_supply }} online |
| [`hardware-fan-speed.sh`](hardware-fan-speed.sh) | Hardware Fan Speed | rotrpm | {{ chip_name }} {{ sensor }} |

### hardware-temperature-monitor.sh — Hardware Temperature Monitor

Температуры сенсоров hwmon и критические пороги.

- **Единица:** `celsius`
- **Серии:** {{ chip_name }} {{ sensor }}, {{ chip_name }} {{ sensor }} Critical
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/hardware-misc/hardware-temperature-monitor.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### cooling-device-utilization.sh — Cooling Device Utilization

Загрузка кулеров (fan/throttle) относительно максимума, %.

- **Единица:** `percent`
- **Серии:** {{name}} - {{type}}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/hardware-misc/cooling-device-utilization.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### power-supply.sh — Power Supply

Онлайн-статус блоков питания (1 = активен).

- **Единица:** `bool_yes_no`
- **Серии:** {{ power_supply }} online
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/hardware-misc/power-supply.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### hardware-fan-speed.sh — Hardware Fan Speed

Обороты вентиляторов (RPM) из hwmon.

- **Единица:** `rotrpm`
- **Серии:** {{ chip_name }} {{ sensor }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/hardware-misc/hardware-fan-speed.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
