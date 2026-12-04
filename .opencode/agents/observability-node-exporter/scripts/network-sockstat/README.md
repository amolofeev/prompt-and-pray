---
disabled: true
---

# Network Sockstat

Строка 14 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`sockstat-tcp.sh`](sockstat-tcp.sh) | Sockstat TCP | short | Allocated Sockets, In-Use Sockets, Orphaned Sockets, TIME_WAIT Sockets |
| [`sockstat-udp.sh`](sockstat-udp.sh) | Sockstat UDP | short | UDPLite - In-Use Sockets, UDP - In-Use Sockets |
| [`sockstat-used.sh`](sockstat-used.sh) | Sockstat Used | short | Total sockets |
| [`sockstat-frag-raw.sh`](sockstat-frag-raw.sh) | Sockstat FRAG / RAW | short | FRAG - In-Use Sockets, RAW - In-Use Sockets |
| [`sockstat-memory-size.sh`](sockstat-memory-size.sh) | Sockstat Memory Size | bytes | TCP, UDP, Fragmentation |
| [`sockstat-average-socket-memory.sh`](sockstat-average-socket-memory.sh) | Sockstat Average Socket Memory | bytes | TCP, UDP |
| [`tcp-udp-kernel-buffer-memory-pages.sh`](tcp-udp-kernel-buffer-memory-pages.sh) | TCP/UDP Kernel Buffer Memory Pages | short | TCP, UDP |
| [`softnet-packets.sh`](softnet-packets.sh) | Softnet Packets | pps | CPU {{cpu}} - Processed, CPU {{cpu}} - Dropped |
| [`softnet-out-of-quota.sh`](softnet-out-of-quota.sh) | Softnet Out of Quota | eps | CPU {{cpu}} - Times Squeezed |
| [`softnet-rps.sh`](softnet-rps.sh) | Softnet RPS | pps | CPU {{cpu}} - Processed, CPU {{cpu}} - Dropped |

### sockstat-tcp.sh — Sockstat TCP

TCP-сокеты: allocated, in-use, orphan, TIME_WAIT.

- **Единица:** `short`
- **Серии:** Allocated Sockets, In-Use Sockets, Orphaned Sockets, TIME_WAIT Sockets
- **Запросов в панели:** 4

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/sockstat-tcp.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### sockstat-udp.sh — Sockstat UDP

UDP и UDPLite сокеты in-use.

- **Единица:** `short`
- **Серии:** UDPLite - In-Use Sockets, UDP - In-Use Sockets
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/sockstat-udp.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### sockstat-used.sh — Sockstat Used

Всего используемых сокетов всех протоколов.

- **Единица:** `short`
- **Серии:** Total sockets
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/sockstat-used.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### sockstat-frag-raw.sh — Sockstat FRAG / RAW

FRAG и RAW сокеты in-use.

- **Единица:** `short`
- **Серии:** FRAG - In-Use Sockets, RAW - In-Use Sockets
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/sockstat-frag-raw.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### sockstat-memory-size.sh — Sockstat Memory Size

Память ядра под TCP/UDP/фрагментацию.

- **Единица:** `bytes`
- **Серии:** TCP, UDP, Fragmentation
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/sockstat-memory-size.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### sockstat-average-socket-memory.sh — Sockstat Average Socket Memory

Средняя память на один TCP/UDP сокет (для тюнинга буферов).

- **Единица:** `bytes`
- **Серии:** TCP, UDP
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/sockstat-average-socket-memory.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-udp-kernel-buffer-memory-pages.sh — TCP/UDP Kernel Buffer Memory Pages

Память TCP/UDP сокетов в страницах.

- **Единица:** `short`
- **Серии:** TCP, UDP
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/tcp-udp-kernel-buffer-memory-pages.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### softnet-packets.sh — Softnet Packets

Softnet: обработано и дропнуто пакетов по CPU.

- **Единица:** `pps`
- **Серии:** CPU {{cpu}} - Processed, CPU {{cpu}} - Dropped
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/softnet-packets.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### softnet-out-of-quota.sh — Softnet Out of Quota

Softnet: сколько раз не успели разобрать очередь (times squeezed).

- **Единица:** `eps`
- **Серии:** CPU {{cpu}} - Times Squeezed
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/softnet-out-of-quota.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### softnet-rps.sh — Softnet RPS

RPS: пакеты, обработанные/дропнутые по CPU.

- **Единица:** `pps`
- **Серии:** CPU {{cpu}} - Processed, CPU {{cpu}} - Dropped
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-sockstat/softnet-rps.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
