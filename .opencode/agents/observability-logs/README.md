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
```

## Индекс скриптов

| Скрипт | Назначение | Вызов |
| --- | --- | --- |
| `scripts/loki-services.sh` | Список `service_name` за окно (окно задаётся `--since`/`--from`) | `scripts/loki-services.sh --since 7d --json` |
| `scripts/loki-logs.sh` | Логи сервиса/всех с фильтром по уровню (`eq`/`ge`/`ne`) и времени | `scripts/loki-logs.sh -s loki -l error` |
| `scripts/loki-errors.sh` | Сводка ошибок: счёт, динамика, топ сообщений | `scripts/loki-errors.sh --service 'books.*'` |

## Правила для скриптов

- Только в `scripts/`, никакого кода в других местах.
- Самодостаточность: аргументы, код выхода, вывод в stdout/stderr.
- Каждый скрипт — строка в таблице выше (назначение и пример вызова).
