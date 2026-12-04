---
disabled: true
---

# Network Netstat

Строка 15 дашборда Node Exporter Full (`rYdddlPWk`).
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
| [`netstat-ip-in-out-octets.sh`](netstat-ip-in-out-octets.sh) | Netstat IP In / Out Octets | Bps | IP Rx in, IP Tx out |
| [`tcp-in-out.sh`](tcp-in-out.sh) | TCP In / Out | pps | TCP Rx in, TCP Tx out |
| [`udp-in-out.sh`](udp-in-out.sh) | UDP In / Out | pps | UDP Rx in, UDP Tx out |
| [`icmp-in-out.sh`](icmp-in-out.sh) | ICMP In / Out | pps | ICMP Rx in, ICMP Tx out |
| [`tcp-errors.sh`](tcp-errors.sh) | TCP Errors | pps | Listen Overflows, Listen Drops, SYN Retransmits, Segment Retransmits, Receive Errors, RST Sent, Receive Queue Drops, Out-of-order Queued, TCP Timeouts |
| [`udp-errors.sh`](udp-errors.sh) | UDP Errors | pps | UDP Rx in Errors, UDP No Listener, UDPLite Rx in Errors, UDP Rx in Buffer Errors, UDP Tx out Buffer Errors |
| [`icmp-errors.sh`](icmp-errors.sh) | ICMP Errors | pps | ICMP Rx In |
| [`tcp-syncookie.sh`](tcp-syncookie.sh) | TCP SynCookie | eps | SYN Cookies Failed, SYN Cookies Validated, SYN Cookies Sent |
| [`tcp-connections.sh`](tcp-connections.sh) | TCP Connections | short | Current Connections, Max Connections |
| [`udp-queue.sh`](udp-queue.sh) | UDP Queue | short | UDP Rx in Queue, UDP Tx out Queue |
| [`tcp-direct-transition.sh`](tcp-direct-transition.sh) | TCP Direct Transition | eps | Active Opens, Passive Opens |
| [`tcp-stat-persistent.sh`](tcp-stat-persistent.sh) | TCP Stat Persistent | short | Established, FIN_WAIT2, Listen, TIME_WAIT, CLOSE_WAIT |
| [`tcp-stat-transient.sh`](tcp-stat-transient.sh) | TCP Stat Transient | short | SYN_SENT, SYN_RECV, FIN_WAIT1, CLOSE, LAST_ACK, CLOSING |
| [`tcp-socket-queue.sh`](tcp-socket-queue.sh) | TCP Socket Queue | bytes | RX Queued (waiting to be read), TX Queued (waiting to be sent) |

### netstat-ip-in-out-octets.sh — Netstat IP In / Out Octets

IP-октеты rx/tx в секунду (/proc/net/netstat).

- **Единица:** `Bps`
- **Серии:** IP Rx in, IP Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/netstat-ip-in-out-octets.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-in-out.sh — TCP In / Out

TCP-сегменты rx/tx в секунду.

- **Единица:** `pps`
- **Серии:** TCP Rx in, TCP Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-in-out.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### udp-in-out.sh — UDP In / Out

UDP-датаграммы rx/tx в секунду.

- **Единица:** `pps`
- **Серии:** UDP Rx in, UDP Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/udp-in-out.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### icmp-in-out.sh — ICMP In / Out

ICMP-сообщения rx/tx в секунду.

- **Единица:** `pps`
- **Серии:** ICMP Rx in, ICMP Tx out
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/icmp-in-out.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-errors.sh — TCP Errors

TCP-ошибки: переполнения listen, дропы, ретрансмиты, RST, таймауты.

- **Единица:** `pps`
- **Серии:** Listen Overflows, Listen Drops, SYN Retransmits, Segment Retransmits, Receive Errors, RST Sent, Receive Queue Drops, Out-of-order Queued, TCP Timeouts
- **Запросов в панели:** 9

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-errors.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### udp-errors.sh — UDP Errors

UDP-ошибки: нет слушателя, переполнение буферов rx/tx.

- **Единица:** `pps`
- **Серии:** UDP Rx in Errors, UDP No Listener, UDPLite Rx in Errors, UDP Rx in Buffer Errors, UDP Tx out Buffer Errors
- **Запросов в панели:** 5

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/udp-errors.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### icmp-errors.sh — ICMP Errors

Входящие ICMP-ошибки в секунду.

- **Единица:** `pps`
- **Серии:** ICMP Rx In
- **Запросов в панели:** 1

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/icmp-errors.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-syncookie.sh — TCP SynCookie

SYN cookies: отправлено/проверено/провалено (защита от SYN-flood).

- **Единица:** `eps`
- **Серии:** SYN Cookies Failed, SYN Cookies Validated, SYN Cookies Sent
- **Запросов в панели:** 3

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-syncookie.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-connections.sh — TCP Connections

Текущие TCP-соединения и максимальный лимит.

- **Единица:** `short`
- **Серии:** Current Connections, Max Connections
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-connections.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### udp-queue.sh — UDP Queue

Очереди UDP rx/tx.

- **Единица:** `short`
- **Серии:** UDP Rx in Queue, UDP Tx out Queue
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/udp-queue.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-direct-transition.sh — TCP Direct Transition

Открытия TCP: активные (исходящие) и пассивные (входящие) в секунду.

- **Единица:** `eps`
- **Серии:** Active Opens, Passive Opens
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-direct-transition.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-stat-persistent.sh — TCP Stat Persistent

TCP-сокеты в устойчивых состояниях: established, fin_wait2, listen, time_wait, close_wait.

- **Единица:** `short`
- **Серии:** Established, FIN_WAIT2, Listen, TIME_WAIT, CLOSE_WAIT
- **Запросов в панели:** 5

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-stat-persistent.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-stat-transient.sh — TCP Stat Transient

TCP-сокеты в переходных состояниях: syn_sent, syn_recv, fin_wait1, close, last_ack, closing.

- **Единица:** `short`
- **Серии:** SYN_SENT, SYN_RECV, FIN_WAIT1, CLOSE, LAST_ACK, CLOSING
- **Запросов в панели:** 6

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-stat-transient.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```

### tcp-socket-queue.sh — TCP Socket Queue

Очереди TCP-сокета: rx_queued (приложение не читает) и tx_queued (не отправляется).

- **Единица:** `bytes`
- **Серии:** RX Queued (waiting to be read), TX Queued (waiting to be sent)
- **Запросов в панели:** 2

```bash
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-socket-queue.sh \
  --selector '{job="node",instance="node-exporter:9100"}' \
  --since 6h --step 5m
```
