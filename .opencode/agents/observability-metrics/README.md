# [AI] observability-metrics — агент и его скрипты

Директория агента. Определение агента — `agent.md`
(ID `observability-metrics`), здесь же живут его скрипты.

## Структура

```text
.opencode/agents/observability-metrics/
├── agent.md      # frontmatter + системный промпт агента
├── README.md     # этот файл
└── scripts/      # исполняемые скрипты агента
```

## Индекс скриптов

| Скрипт | Назначение | Вызов |
| --- | --- | --- |
| `scripts/node-stats.sh` | Статистика по узлам: CPU (по режимам), RAM, swap, disk, сеть; справочные (ядра, uptime, объёмы). `--metric full` — всё одним вызовом. `--list` — справочник ключей | `scripts/node-stats.sh --metric full --node laptop` |

## Правила для скриптов

- Только в `scripts/`, никакого кода в других местах.
- Самодостаточность: аргументы, код выхода, вывод в stdout/stderr.
- Каждый скрипт — строка в таблице выше (назначение и пример вызова).
