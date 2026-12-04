---
disabled: true
---

# [AI] observability-node-exporter — агент метрик Node Exporter

Директория агента. Определение — `agent.md` (ID
`observability-node-exporter`).

Скрипты лежат рядом, в `scripts/`, и повторяют панели дашборда Node Exporter
Full (`rYdddlPWk`). Имена: `scripts/<строка>/<панель>.sh`, discovery — в корне
`scripts/`.

## Структура

```text
.opencode/agents/observability-node-exporter/
├── agent.md               # frontmatter + системный промпт агента
├── README.md              # этот файл
└── scripts/               # исполняемые скрипты агента
    ├── discover.sh        # шаг 0: датасорсы и цели
    ├── _lib.sh            # общая часть скриптов панелей
    ├── _generate.py       # генератор скриптов из каталога панелей
    ├── README.md          # общая документация по скриптам
    ├── quick/             # строка 1: Quick CPU / Mem / Disk
    ├── basic/             # строка 2: Basic
    ├── cpu-memory-net-disk/   # строка 3
    ├── memory-meminfo/        # строка 4
    ├── memory-vmstat/         # строка 5
    ├── system-timesync/       # строка 6
    ├── system-processes/      # строка 7
    ├── system-misc/           # строка 8
    ├── hardware-misc/         # строка 9
    ├── systemd/               # строка 10
    ├── storage-disk/          # строка 11
    ├── storage-filesystem/    # строка 12
    ├── network-traffic/       # строка 13
    ├── network-sockstat/      # строка 14
    ├── network-netstat/       # строка 15
    └── node-exporter/         # строка 16
```

Документация по каждой строке и каждому скрипту — `README.md` внутри папки
строки. Общая документация — `scripts/README.md`.

## Порядок работы агента

1. `scripts/discover.sh` — получить датасорс и цели (`job` + `instance`),
   при необходимости с теми же `--since`/`--from`/`--to`, что и у запроса
   метрик.
2. Выбрать скрипт панели по таблице из `agent.md`.
3. Запустить его с `--selector`, `--ds`, окном и шагом.
4. Отчитаться: avg/min/max/last + динамика по шагам, по каждому узлу.

## Индекс

| Инструмент | Назначение | Вызов |
| --- | --- | --- |
| `scripts/discover.sh` | Все Prometheus-датасорсы и все цели скрейпа; готовые `job`/`instance` для селектора | `scripts/discover.sh --since 6h` |
| `scripts/quick/quick.sh` | Строка 1 целиком: pressure, CPU busy, LA, RAM/swap/root FS, ядра, объёмы, uptime | `scripts/quick/quick.sh --selector '…'` |
| `scripts/<строка>/<панель>.sh` | Одна панель дашборда (строки 2–16) | `scripts/storage-disk/disk-read-write-iops.sh --selector '…' --since 1h --step 5m` |

## Правила

- Скрипты только запускаются, не редактируются агентом.
- Один скрипт — один вызов, без циклов и склейки команд.
- Пустой результат — отсутствие метрики у цели, а не ошибка скрипта.
