---
disabled: true
---

# Systemd

Строка 10 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`systemd-units-state.sh`](systemd-units-state.sh) | Systemd Units State | short | Activating, Active, Deactivating, Failed, Inactive |
| [`systemd-sockets-current.sh`](systemd-sockets-current.sh) | Systemd Sockets Current | short | {{ name }} |
| [`systemd-sockets-accepted.sh`](systemd-sockets-accepted.sh) | Systemd Sockets Accepted | eps | {{ name }} |
| [`systemd-sockets-refused.sh`](systemd-sockets-refused.sh) | Systemd Sockets Refused | eps | {{ name }} |

### systemd-units-state.sh — Systemd Units State

Число systemd-юнитов по состояниям (active/failed/…).

- **Единица:** `short`
- **Серии:** Activating, Active, Deactivating, Failed, Inactive
- **Запросов в панели:** 5

```bash
.opencode/agents/observability-node-exporter/scripts/systemd/systemd-units-state.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### systemd-sockets-current.sh — Systemd Sockets Current

Текущие соединения по systemd-сокетам.

- **Единица:** `short`
- **Серии:** {{ name }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/systemd/systemd-sockets-current.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### systemd-sockets-accepted.sh — Systemd Sockets Accepted

Принятые соединения по systemd-сокетам в секунду.

- **Единица:** `eps`
- **Серии:** {{ name }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/systemd/systemd-sockets-accepted.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### systemd-sockets-refused.sh — Systemd Sockets Refused

Отказы соединений по systemd-сокетам в секунду.

- **Единица:** `eps`
- **Серии:** {{ name }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/systemd/systemd-sockets-refused.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
