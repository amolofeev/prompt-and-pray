---
disabled: true
---

# [AI] observability-logs — агент и его скрипты

Директория агента. Определение агента — `agent.md`
(ID `observability-logs`), здесь же живут его скрипты.

## Структура

```text
.opencode/agents/observability-logs/
├── agent.md      # frontmatter + системный промпт агента
├── README.md     # этот файл
└── scripts/      # исполняемые скрипты агента
    ├── filters.sh   # ось «фильтры»: метки, значения, стримы, поля
    ├── metrics.sh   # ось «метрики»: счёт, динамика, объём
    ├── logs.sh      # ось «логи»: выборка, топ, паттерны
    └── _lib.sh      # общая библиотека (не запускается напрямую)
```

## Индекс скриптов

| Скрипт | Назначение | Вызов |
| --- | --- | --- |
| `scripts/filters.sh` | Метки Loki, их значения, стримы, поля metadata | `scripts/filters.sh --values service_name` |
| `scripts/metrics.sh` | Счёт по метке, динамика, объём — без тел сообщений | `scripts/metrics.sh --mode timeline --since 6h` |
| `scripts/logs.sh` | Тела логов: выборка, топ сообщений, паттерны | `scripts/logs.sh -s loki -l error` |

Подробности по каждому скрипту — `scripts/README.md`.

## Правила для скриптов

- Только в `scripts/`, никакого кода в других местах.
- Самодостаточность: аргументы, код выхода, вывод в stdout/stderr.
- Каждый скрипт — строка в таблице выше (назначение и пример вызова).
