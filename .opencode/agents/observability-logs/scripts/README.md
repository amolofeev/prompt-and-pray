---
disabled: true
---

# [AI] observability-logs — скрипты агента

Три оси работы с Loki, по одному скрипту на ось, плюс общая библиотека:

| Скрипт | Ось | Назначение |
| --- | --- | --- |
| `filters.sh` | фильтры | метки, их значения, стримы, поля structured metadata |
| `metrics.sh` | метрики | счёт по метке, динамика по шагам, объём (всплески) |
| `logs.sh` | логи | тела сообщений: выборка, топ сгруппированных, паттерны |
| `_lib.sh` | — | общая часть: датасорс, окно, сборка LogQL, рендер |

Агент строит запросы только через эти обвязки. Прямой `gcx` разрешён для
нестандартных случаев (см. `agent.md`), но типовые задачи — только скриптами.

## Общие опции (metrics.sh и logs.sh)

| Флаг | Смысл |
| --- | --- |
| `-s, --service NAME` | сервис по `service_name` (можно повторять) |
| `-l, --level LEVEL` | уровень: `trace…critical` |
| `--op OP` | сравнение уровня: `eq`/`ge`/`ne` |
| `-i` | игнорировать регистр в `--grep`/`--grep-not` |
| `--grep RE` | строки, содержащие RE (можно повторять, условия AND) |
| `--grep-not RE` | исключить строки с RE |
| `--since DUR` | окно назад от now |
| `--from` / `--to` | явный интервал (RFC3339 или unix) |
| `--ds NAME\|UID` | Loki-датасорс (по умолчанию — первый Loki) |
| `--json` | машинный вывод |

`--since` и `--from` взаимоисключающи. Время — UTC. Альтернативы в `--grep`
пиши внутри одного regex: `-i --grep 'loading|loaded'`. Повтор `--grep` — AND.

## filters.sh

```bash
S=.opencode/agents/observability-logs/scripts
"$S/filters.sh"                       # список меток
"$S/filters.sh" --values service_name # значения метки
"$S/filters.sh" --values job --match '{service_name="loki"}'
"$S/filters.sh" --streams --match '{service_name="loki"}'
"$S/filters.sh" --fields --match '{service_name="loki"}'
"$S/filters.sh" --all                 # метки и все значения
```

## metrics.sh

```bash
S=.opencode/agents/observability-logs/scripts
"$S/metrics.sh" --since 1h                       # счёт по сервисам
"$S/metrics.sh" --mode count --grep error        # одно число: сколько строк
"$S/metrics.sh" --mode timeline --step 15m       # динамика по шагам
"$S/metrics.sh" --mode volume --since 6h         # объём (пик помечен *)
"$S/metrics.sh" --by container --since 1h        # группировка по метке
"$S/metrics.sh" --level error --since 24h        # только ошибки
```

- `--mode`: `counts` (по умолчанию), `count` (одно число), `timeline`, `volume`.
- `--by LABEL`: метка группировки, по умолчанию `service_name`.
- Числа точные и за всё окно — в том числе при явном `--from`/`--to`.

## logs.sh

```bash
S=.opencode/agents/observability-logs/scripts
"$S/logs.sh" -s loki -l error --since 30m          # сырые логи
"$S/logs.sh" -l warn --op ge --since 30m           # все сервисы, >= warn
"$S/logs.sh" -i --grep 'loading|loaded'            # OR по regex, без регистра
"$S/logs.sh" --grep-not healthcheck --since 2h     # исключить шум
"$S/logs.sh" --mode top -s grafana -l error        # топ + время первого/последнего
"$S/logs.sh" --mode patterns -s loki               # паттерны (fallback на top)
"$S/logs.sh" -s loki --json --limit 20             # машинный вывод
```

- `--mode`: `query` (по умолчанию), `top`, `patterns`.
- `--mode top` показывает частые сообщения, их долю и время первого/последнего
  появления — это обзор тела сервиса, с него начинай знакомство с логами.
- `--limit`: строк для `query` (50), размер выборки для `top` (5000).
- `--top N`: сколько сообщений в топе (10). `--step DUR`: шаг для patterns.
- `-o/--format`: `raw` (по умолчанию), `csv`, `json`, `table`, `wide`.

`patterns` требует Loki с patterns API; если его нет, скрипт сам отдаёт
`--mode top` (та же суть — какие сообщения повторяются).

## Коды выхода

`0` успех · `2` аргументы · `3` нет gcx/jq · `4` нет Loki-датасорса ·
`5` ошибка запроса.
