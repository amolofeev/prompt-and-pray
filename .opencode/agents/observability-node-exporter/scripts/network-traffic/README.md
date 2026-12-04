---
disabled: true
---

# Network Traffic

Строка 13 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`network-traffic-by-packets.sh`](network-traffic-by-packets.sh) | Network Traffic by Packets | pps | {{device}} - Rx in, {{device}} - Tx out |
| [`network-traffic-errors.sh`](network-traffic-errors.sh) | Network Traffic Errors | pps | {{device}} - Rx in, {{device}} - Tx out |
| [`network-traffic-drop.sh`](network-traffic-drop.sh) | Network Traffic Drop | pps | {{device}} - Rx in, {{device}} - Tx out |
| [`network-traffic-compressed.sh`](network-traffic-compressed.sh) | Network Traffic Compressed | pps | {{device}} - Rx in, {{device}} - Tx out |
| [`network-traffic-multicast.sh`](network-traffic-multicast.sh) | Network Traffic Multicast | pps | {{device}} - Rx in |
| [`network-traffic-nohandler.sh`](network-traffic-nohandler.sh) | Network Traffic NoHandler | pps | {{device}} - Rx in |
| [`network-traffic-frame.sh`](network-traffic-frame.sh) | Network Traffic Frame | pps | {{device}} - Rx in |
| [`network-traffic-fifo.sh`](network-traffic-fifo.sh) | Network Traffic Fifo | pps | {{device}} - Rx in, {{device}} - Tx out |
| [`network-traffic-collision.sh`](network-traffic-collision.sh) | Network Traffic Collision | pps | {{device}} - Tx out |
| [`network-traffic-carrier-errors.sh`](network-traffic-carrier-errors.sh) | Network Traffic Carrier Errors | pps | {{device}} - Tx out |
| [`arp-entries.sh`](arp-entries.sh) | ARP Entries | short | {{ device }} ARP Table |
| [`nf-conntrack.sh`](nf-conntrack.sh) | NF Conntrack | short | NF conntrack entries, NF conntrack limit |
| [`network-operational-status.sh`](network-operational-status.sh) | Network Operational Status | bool_yes_no | {{device}} - Physical link |
| [`speed.sh`](speed.sh) | Speed | bps | {{ device }} |
| [`mtu.sh`](mtu.sh) | MTU | none | {{ device }} |

### network-traffic-by-packets.sh — Network Traffic by Packets

Пакеты rx/tx в секунду по интерфейсам.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-by-packets.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-errors.sh — Network Traffic Errors

Ошибки пакетов rx/tx в секунду.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-errors.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-drop.sh — Network Traffic Drop

Дропы пакетов rx/tx в секунду.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-drop.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-compressed.sh — Network Traffic Compressed

Сжатые пакеты rx/tx (PPP/SLIP и подобные).

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-compressed.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-multicast.sh — Network Traffic Multicast

Входящий multicast в секунду.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-multicast.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-nohandler.sh — Network Traffic NoHandler

Пакеты без обработчика протокола в секунду.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-nohandler.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-frame.sh — Network Traffic Frame

Ошибки кадров (frame) на приёме.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-frame.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-fifo.sh — Network Traffic Fifo

Переполнения FIFO-буферов rx/tx.

- **Единица:** `pps`
- **Серии:** {{device}} - Rx in, {{device}} - Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-fifo.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-collision.sh — Network Traffic Collision

Коллизии при передаче (half-duplex/legacy).

- **Единица:** `pps`
- **Серии:** {{device}} - Tx out
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-collision.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-traffic-carrier-errors.sh — Network Traffic Carrier Errors

Carrier-ошибки передачи (кабель/duplex).

- **Единица:** `pps`
- **Серии:** {{device}} - Tx out
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-traffic-carrier-errors.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### arp-entries.sh — ARP Entries

Число ARP-записей по интерфейсам.

- **Единица:** `short`
- **Серии:** {{ device }} ARP Table
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/arp-entries.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### nf-conntrack.sh — NF Conntrack

NF conntrack: занятые записи и лимит.

- **Единица:** `short`
- **Серии:** NF conntrack entries, NF conntrack limit
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/nf-conntrack.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### network-operational-status.sh — Network Operational Status

Статус линка: up/down (carrier) по интерфейсам.

- **Единица:** `bool_yes_no`
- **Серии:** {{device}} - Physical link
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/network-operational-status.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### speed.sh — Speed

Максимальная скорость интерфейса в бит/с (паспортная, не текущая).

- **Единица:** `bps`
- **Серии:** {{ device }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/speed.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### mtu.sh — MTU

MTU интерфейсов.

- **Единица:** `none`
- **Серии:** {{ device }}
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-traffic/mtu.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
