---
disabled: true
---

# Quick CPU / Mem / Disk (строка 1)

`quick.sh` — вся первая строка дашборда Node Exporter Full (`rYdddlPWk`)
одним отчётом: 11 мгновенных панелей (stat/gauge), а не временные ряды.

В отличие от остальных скриптов, `quick` не делится на отдельные файлы по
панелям и работает с мгновенным срезом.

## Запуск

```bash
.opencode/agents/observability-node-exporter/scripts/quick/quick.sh \
  --selector '{job="node",instance="node-exporter:9100"}'

.opencode/agents/observability-node-exporter/scripts/quick/quick.sh --selector '…' --json
.opencode/agents/observability-node-exporter/scripts/quick/quick.sh --selector '…' --rate 5m
.opencode/agents/observability-node-exporter/scripts/quick/quick.sh --selector '…' --time 2026-12-04T00:00:00Z
```

Список целей и готовых селекторов: `.opencode/agents/observability-node-exporter/scripts/discover.sh`.

## Параметры

| Флаг | Смысл |
|---|---|
| `--selector SEL` | обязателен, напр. `{job="node",instance="node-exporter:9100"}` |
| `--ds NAME\|UID` | prometheus-датасорс (по умолчанию — дефолтный) |
| `--rate DUR` | окно `rate()`, аналог `$__rate_interval` (по умолчанию `1m`) |
| `--time T` | момент среза (по умолчанию `now`) |
| `--json` | машинный вывод |
| `-h`, `--help` | справка |

`--time` — точка, а не диапазон: значения панелей строки 1 мгновенные.
`rate(...)` всё равно смотрит назад на окно `--rate`. Время в `--time` — UTC,
в отчёте это помечено.

**Время — UTC.** Prometheus хранит и отдаёт время в UTC; локальную зону
(например, МСК = UTC+3) переводи в UTC сам до вызова: 2:00 МСК = 23:00 UTC
предыдущих суток.

## Панели и поля JSON

| Панель | Поле JSON | Единица |
|---|---|---|
| Pressure — CPU | `panels.pressure.cpu` | percentunit (доля 0–1) |
| Pressure — Mem | `panels.pressure.memory` | percentunit |
| Pressure — I/O | `panels.pressure.io` | percentunit |
| Pressure — Irq | `panels.pressure.irq` | percentunit |
| CPU Busy | `panels.cpu_busy` | percent |
| Sys Load | `panels.sys_load` | percent |
| RAM Used | `panels.ram_used` | percent |
| SWAP Used | `panels.swap_used` | percent |
| Root FS Used | `panels.rootfs_used` | percent |
| CPU Cores | `panels.cpu_cores` | short |
| RAM Total | `panels.ram_total` | bytes |
| SWAP Total | `panels.swap_total` | bytes |
| RootFS Total | `panels.rootfs_total` | bytes |
| Uptime | `panels.uptime` | s |

Дополнительно в JSON: `datasource`, `selector`, `rate`, `time`, `target_up`,
`swap_disabled`.

## Особенности

- **Pressure** в дашборде в `percentunit` (доля 0–1); в отчёте умножается на
  100 и печатается в `%`.
- **SWAP Used** при `SwapTotal=0` показывает «отключён (0 байт)», а не `NaN`:
  формула дашборда при нулевом swap даёт `0/0`.
- **Root FS Used** берёт максимум, если `mountpoint="/"` вернул несколько ФС.
- Если `up=0` (цель не скрейпится), печатается предупреждение, а значения
  будут пустыми.
- `Uptime` = `node_time_seconds - node_boot_time_seconds`, печатается
  человекочитаемо.
