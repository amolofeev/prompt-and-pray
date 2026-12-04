---
disabled: true
---

# [AI] observability-node-exporter — скрипты дашборда Node Exporter Full (`rYdddlPWk`)

Скрипты повторяют панели дашборда Grafana и отдают те же величины в виде
текстовых отчётов (сводка + значения по шагам). Работают только с Prometheus
через `gcx`.

Каталог панелей: `panels.json` (машинный, рядом со скриптами).

## Структура

```text
.opencode/agents/observability-node-exporter/scripts/
├── discover.sh              # шаг 0: датасорсы и цели (в корне)
├── _lib.sh                  # общая часть всех скриптов панелей
├── _generate.py             # генератор скриптов из каталога панелей
├── quick/
│   ├── quick.sh             # строка 1 целиком (Quick CPU / Mem / Disk)
│   └── README.md
├── basic/                   # строка 2  (Basic CPU / Mem / Net / Disk)
├── cpu-memory-net-disk/     # строка 3
├── memory-meminfo/          # строка 4
├── memory-vmstat/           # строка 5
├── system-timesync/         # строка 6
├── system-processes/        # строка 7
├── system-misc/             # строка 8
├── hardware-misc/           # строка 9
├── systemd/                 # строка 10
├── storage-disk/            # строка 11
├── storage-filesystem/      # строка 12
├── network-traffic/         # строка 13
├── network-sockstat/        # строка 14
├── network-netstat/         # строка 15
└── node-exporter/           # строка 16
```

В каждой папке строки:

- `<график>.sh` — один скрипт на одну панель дашборда;
- `README.md` — документация по всем скриптам строки (назначение, единица,
  серии, пример запуска).

## Единые параметры графиков

У всех скриптов строк 2–16 одинаковый CLI (кроме `quick/quick.sh`):

| Флаг | Смысл |
|---|---|
| `--selector SEL` | обязателен, напр. `{job="node",instance="node-exporter:9100"}` |
| `--ds NAME\|UID` | prometheus-датасорс (по умолчанию — дефолтный) |
| `--since DUR` | диапазон от `now-DUR` (по умолчанию `1h`) |
| `--from T` / `--to T` | произвольный диапазон |
| `--step DUR` | шаг диапазона (по умолчанию `1m`) |
| `--time T` | мгновенный срез вместо диапазона |
| `--rate DUR` | окно `rate()` (по умолчанию = `--step`, как `$__rate_interval`) |
| `--mode M` | `summary` / `timeline` / `both` (по умолчанию `both`) |
| `--json` | машинный вывод (сырые значения + статистика) |

`--time` несовместим с диапазоном; `--since` и `--from` взаимоисключающие;
`--step` имеет смысл только с диапазоном.

**Время — UTC.** Параметры времени и колонка «Время» в выводе в UTC; шаги
печатаются с суффиксом `Z` (`12-04 04:45Z`). Локальная зона не применяется,
Prometheus отдаёт время в UTC как есть.

Вывод в markdown:

- **СВОДКА** — по строке на серию: `avg | min | max | last | точек`;
- **ПО ШАГАМ** — значение на каждом шаге;
- `--json` — те же данные машинно (`series[].values[]`, `avg/min/max/last`).

## Шаг 0 — discover.sh

Вводный скрипт. Даёт два блока плоскими строками: какие prometheus-датасорсы
есть и какие узлы в них видны.

```bash
.opencode/agents/observability-node-exporter/scripts/discover.sh                          # последний час
.opencode/agents/observability-node-exporter/scripts/discover.sh --time 2026-12-04T00:00:00Z
.opencode/agents/observability-node-exporter/scripts/discover.sh --since 6h               # последние 6 часов
.opencode/agents/observability-node-exporter/scripts/discover.sh --from 2026-12-03T18:00:00Z --to 2026-12-04T00:00:00Z
.opencode/agents/observability-node-exporter/scripts/discover.sh --since 24h --step 5m
.opencode/agents/observability-node-exporter/scripts/discover.sh --json
```

Вывод:

- **DATASOURCES** — `name|uid|type|url|default`;
- **NODE_INFO** — `ds_name|instance|job|nodename`.

Узлы берутся из `node_uname_info` одним запросом на датасорс
(`count by (job,instance,nodename)`). Одна строка = один набор
`(instance, job, nodename)` за окно. При перезапуске контейнера меняется
`nodename` — это отдельная строка; так и задумано. Набор и значения меток
зависят от времени, поэтому discovery принимает те же временные флаги, что
`gcx metrics query`.

`nodename` есть только у `node_uname_info`; у рабочих метрик (`node_cpu_*`,
`node_memory_*`, `node_filesystem_*`) его нет. Поэтому в PromQL фильтруют по
`job` + `instance`, а `nodename` — человекочитаемый алиас узла.
`instance`/`nodename` — значения как есть: в одном окружении `instance` может
быть IP, в другом — имя; не типизируй их на словах.

## Шаг 1 — quick/quick.sh (строка 1 целиком)

`quick` — исключение: одна панель-строка из 11 stat/gauge-плиток, поэтому это
один скрипт, а не 11 файлов. Параметры отличаются: `--time` (мгновенный срез),
`--rate`, `--json`. Подробно — [`quick/README.md`](quick/README.md).

```bash
.opencode/agents/observability-node-exporter/scripts/quick/quick.sh \
  --selector '{job="node",instance="node-exporter:9100"}'
```

## Шаг 2+ — по одному скрипту на панель

```bash
S='{job="node",instance="node-exporter:9100"}'

.opencode/agents/observability-node-exporter/scripts/basic/cpu-basic.sh            --selector "$S" --since 6h --step 5m
.opencode/agents/observability-node-exporter/scripts/memory-meminfo/memory-slab.sh --selector "$S" --mode summary
.opencode/agents/observability-node-exporter/scripts/storage-disk/disk-read-write-iops.sh --selector "$S" --time now
.opencode/agents/observability-node-exporter/scripts/network-netstat/tcp-errors.sh --selector "$S" --json
```

Полный список — в `README.md` каждой папки строки.

## Как устроен один скрипт

1. Задаёт `SCRIPT_NAME`, `METRIC`, `UNIT`, `TITLE`, текст `USAGE`.
2. Подключает `../_lib.sh`.
3. `parse_args "$@"`, `init_query`.
4. Собирает селекторы с дополнительными метками через `sel_with`
   (например `device!~'rootfs'`, `mountpoint="/"`).
5. Объявляет `EXPRS` — по элементу `стиль|легенда|выражение` на запрос.
6. `collect "${EXPRS[@]}"`, `render`.

Легенды с `{{label}}` рендерятся как шаблон: `{{device}}`, `{{mountpoint}}`,
`{{cpu}}`, `{{chip_name}}` и т.п. подставляются из метрик серии.

## Генерация

Скрипты строк 2–16 сгенерированы из
`panels.json`:

```bash
python3 .opencode/agents/observability-node-exporter/scripts/_generate.py
```

Генератор:

- раскладывает панели по папкам строк;
- заменяет `$node`/`$job` на селектор `--selector` (плейсхолдеры
  `__SEL__`/`__SELn__` разворачиваются в `_lib.sh` без `eval`);
- заменяет `$__rate_interval` на `--rate`;
- добавляет `by (instance)` первой агрегации без группировки, чтобы при
  селекторе на несколько целей значения разных нод не сливались;
- пишет `README.md` строки.

Чтобы поправить отдельный скрипт, правьте каталог панелей и перегенерируйте
либо правьте скрипт вручную — генератор перезапишет файлы.
