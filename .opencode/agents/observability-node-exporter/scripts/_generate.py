#!/usr/bin/env python3
"""Генератор скриптов панелей дашборда Node Exporter Full.

Читает docs/observability/node-exporter-full-panels.json и раскладывает
.opencode/agents/observability-node-exporter/scripts/<row>/<panel>.sh + README.md по строке.

Запуск:
  python3 .opencode/agents/observability-node-exporter/scripts/_generate.py
"""

from __future__ import annotations

import json
import re
import shlex
from pathlib import Path

HERE = Path(__file__).resolve()
OUT = HERE.parent
ROOT = HERE
while ROOT != ROOT.parent and not (ROOT / "docs" / "observability").is_dir():
    ROOT = ROOT.parent
CATALOG = ROOT / "docs" / "observability" / "node-exporter-full-panels.json"

ROW_SLUG = {
    1: "quick",
    2: "basic",
    3: "cpu-memory-net-disk",
    4: "memory-meminfo",
    5: "memory-vmstat",
    6: "system-timesync",
    7: "system-processes",
    8: "system-misc",
    9: "hardware-misc",
    10: "systemd",
    11: "storage-disk",
    12: "storage-filesystem",
    13: "network-traffic",
    14: "network-sockstat",
    15: "network-netstat",
    16: "node-exporter",
}

# Строка 1 остаётся одним скриптом quick/quick.sh (см. quick.sh).
SKIP_ROWS = {1}

SEL_RE = re.compile(r"\{([^{}]*)\}")
NODE_RE = re.compile(r'instance\s*=\s*"\$node"')
JOB_RE = re.compile(r'job\s*=\s*"\$job"')
AGG_RE = re.compile(r"\b(avg|sum|count|min|max)\s*\(")


def add_instance_grouping(expr: str) -> str:
    """Добавляет by (instance) первой агрегации без группировки.

    Дашборд считает одну ноду ($node), поэтому агрегации вроде avg(...)
    теряют instance. Наш --selector может покрывать несколько целей, и тогда
    значения разных нод слились бы. by (instance) этому мешает.
    """
    for match in AGG_RE.finditer(expr):
        after = expr[match.end():]
        if re.match(r"\s*(by|without)\b", after):
            continue
        return (
            expr[: match.start()]
            + match.group(1)
            + " by (instance)("
            + expr[match.end():]
        )
    return expr


def slugify(text: str) -> str:
    text = text.lower().replace("&", " and ")
    text = re.sub(r"[^a-z0-9]+", "-", text)
    return text.strip("-")


def transform_expr(expr: str) -> tuple[str, list[str]]:
    """Заменяет селекторы $node/$job на __SEL__/__SELn__.

    Возвращает (новое выражение, список extras для SELn).
    extras[0] соответствует __SEL1__, и т.д.
    """
    expr = add_instance_grouping(expr)
    expr = expr.replace("$__rate_interval", "__RATE__")
    extras: list[str] = []
    index: dict[str, int] = {}

    def repl(match: re.Match[str]) -> str:
        body = match.group(1)
        if "$node" not in body or "$job" not in body:
            return match.group(0)
        body = NODE_RE.sub("", body)
        body = JOB_RE.sub("", body)
        parts = [p.strip() for p in body.split(",") if p.strip()]
        extra = ",".join(parts)
        if not extra:
            return "__SEL__"
        pos = index.get(extra)
        if pos is None:
            extras.append(extra)
            pos = len(extras)
            index[extra] = pos
        return f"__SEL{pos}__"

    return SEL_RE.sub(repl, expr), extras


def bash_quote(value: str) -> str:
    return shlex.quote(value)


def series_text(legends: list[str]) -> str:
    seen: list[str] = []
    for legend in legends:
        if legend not in seen:
            seen.append(legend)
    return ", ".join(seen) if seen else "—"


def script_source(row_title: str, panel: dict, panel_slug: str) -> str:
    title = panel["title"]
    unit = panel.get("unit") or "none"
    desc = panel.get("description_ru") or panel.get("description") or ""
    legends = [q.get("legend") or title for q in panel["queries"]]

    # Глобальная нумерация extras по всему скрипту, чтобы __SELn__
    # в выражениях совпадали с определениями SELn.
    all_extras: list[str] = []
    seen_extras: set[str] = set()
    for q in panel["queries"]:
        _, extras = transform_expr(q["expr"])
        for extra in extras:
            if extra not in seen_extras:
                seen_extras.add(extra)
                all_extras.append(extra)
    remap = {extra: i for i, extra in enumerate(all_extras, start=1)}

    sel_defs = [
        f'SEL{pos}="$(sel_with "$SEL" {bash_quote(extra)})"'
        for extra, pos in remap.items()
    ]

    exprs: list[str] = []
    for q in panel["queries"]:
        legend = q.get("legend") or title
        expr, _ = transform_expr_local(q["expr"], remap)
        style = "template" if "{{" in legend else "plain"
        exprs.append(f"  {bash_quote(f'{style}|{legend}|{expr}')}")

    usage = [
        f"{panel_slug}.sh — {row_title} / {title}.",
        "",
        desc,
        "",
        f"Единица: {unit}. Серии: {series_text(legends)}.",
        "",
        "Использование:",
        f"  {panel_slug}.sh --selector '{{job=\"node\",instance=\"node-exporter:9100\"}}' [флаги]",
        f"  {panel_slug}.sh --selector '…' --since 6h --step 5m",
        f"  {panel_slug}.sh --selector '…' --json",
        "",
        "Общие флаги:",
        "  --selector SEL  обязателен, напр. '{job=\"node\",instance=\"node-exporter:9100\"}'",
        "  --ds NAME|UID   prometheus-датасорс (по умолчанию — дефолтный)",
        "  --since DUR     диапазон от now-DUR (по умолчанию 1h; UTC)",
        "  --from T / --to T   произвольный диапазон (все времена — UTC)",
        "  --step DUR      шаг диапазона (по умолчанию 1m)",
        "  --time T        мгновенный срез вместо диапазона (все времена — UTC)",
        "  --rate DUR      окно rate() (по умолчанию = --step)",
        "  --mode M        summary | timeline | both (по умолчанию both)",
        "  --json          машинный вывод",
        "  -h, --help      эта справка",
        "",
        "Список целей и селекторов: .opencode/agents/observability-node-exporter/scripts/discover.sh",
    ]
    usage_text = "\n".join(usage)

    header = [
        "#!/usr/bin/env bash",
        f"# {panel_slug}.sh — {row_title} / {title}.",
        "#",
        f"# Повторяет панель «{title}» дашборда Node Exporter Full (rYdddlPWk).",
        *[f"# {line}" for line in desc.splitlines()],
        "#",
        f"# Единица: {unit}. Серии: {series_text(legends)}.",
        "#",
        f"#   {panel_slug}.sh --selector '{{job=\"node\",instance=\"node-exporter:9100\"}}'",
        f"#   {panel_slug}.sh --selector '…' --since 6h --step 5m",
        f"#   {panel_slug}.sh --selector '…' --json",
        "#",
        "# Общие флаги: --ds, --selector, --since/--from/--to/--step, --time,",
        "#               --rate, --mode summary|timeline|both, --json, --help.",
        "# Список целей: .opencode/agents/observability-node-exporter/scripts/discover.sh",
        "",
        f"SCRIPT_NAME={panel_slug}.sh",
        f'METRIC="{ROW_SLUG_BY_TITLE[row_title]}__{panel_slug}"',
        f'UNIT="{unit}"',
        f'TITLE="{row_title} / {title}"',
        "",
        "read -r -d '' USAGE <<'EOF' || true",
        usage_text,
        "EOF",
        "",
        'source "$(dirname "$0")/../_lib.sh"',
        "",
        'parse_args "$@"',
        "init_query",
        "",
    ]
    if sel_defs:
        header.extend(sel_defs)
        header.append("")

    header.append("EXPRS=(")
    header.extend(exprs)
    header.append(")")
    header.append("")
    header.append('collect "${EXPRS[@]}"')
    header.append("render")
    header.append("")
    return "\n".join(header)


def transform_expr_local(expr: str, remap: dict[str, int]) -> tuple[str, list[str]]:
    expr = add_instance_grouping(expr)
    expr = expr.replace("$__rate_interval", "__RATE__")

    def repl(match: re.Match[str]) -> str:
        body = match.group(1)
        if "$node" not in body or "$job" not in body:
            return match.group(0)
        body = NODE_RE.sub("", body)
        body = JOB_RE.sub("", body)
        parts = [p.strip() for p in body.split(",") if p.strip()]
        extra = ",".join(parts)
        if not extra:
            return "__SEL__"
        return f"__SEL{remap[extra]}__"

    return SEL_RE.sub(repl, expr), []


ROW_SLUG_BY_TITLE: dict[str, str] = {}


def row_readme(row_index: int, row_title: str, row_slug: str, panels: list[dict]) -> str:
    lines = [
        f"# {row_title}",
        "",
        f"Строка {row_index} дашборда Node Exporter Full (`rYdddlPWk`).",
        "Скрипты повторяют панели этой строки теми же PromQL-выражениями.",
        "",
        "## Общие параметры",
        "",
        "У всех скриптов строки одинаковый CLI:",
        "",
        "| Флаг | Смысл |",
        "|---|---|",
        "| `--selector SEL` | обязателен, напр. `{job=\"node\",instance=\"node-exporter:9100\"}` |",
        "| `--ds NAME\\|UID` | prometheus-датасорс (по умолчанию — дефолтный) |",
        "| `--since DUR` | диапазон от `now-DUR` (по умолчанию `1h`; UTC) |",
        "| `--from T` / `--to T` | произвольный диапазон; времена — UTC |",
        "| `--step DUR` | шаг диапазона (по умолчанию `1m`) |",
        "| `--time T` | мгновенный срез вместо диапазона; времена — UTC |",
        "| `--rate DUR` | окно `rate()` (по умолчанию = `--step`, как `$__rate_interval`) |",
        "| `--mode M` | `summary` / `timeline` / `both` (по умолчанию `both`) |",
        "| `--json` | машинный вывод |",
        "",
        "Список целей и готовых селекторов: `.opencode/agents/observability-node-exporter/scripts/discover.sh`.",
        "",
        "## Скрипты",
        "",
        "| Скрипт | Панель | Единица | Серии |",
        "|---|---|---|---|",
    ]
    for panel in panels:
        panel_slug = slugify(panel["title"])
        legends = [q.get("legend") or panel["title"] for q in panel["queries"]]
        lines.append(
            f"| [`{panel_slug}.sh`]({panel_slug}.sh) | {panel['title']} | "
            f"{panel.get('unit') or 'none'} | {series_text(legends)} |"
        )
    lines.append("")

    for panel in panels:
        panel_slug = slugify(panel["title"])
        legends = [q.get("legend") or panel["title"] for q in panel["queries"]]
        desc = panel.get("description_ru") or panel.get("description") or ""
        lines.extend(
            [
                f"### {panel_slug}.sh — {panel['title']}",
                "",
                desc,
                "",
                f"- **Единица:** `{panel.get('unit') or 'none'}`",
                f"- **Серии:** {series_text(legends)}",
                f"- **Запросов в панели:** {len(panel['queries'])}",
                "",
                "```bash",
                f".opencode/agents/observability-node-exporter/scripts/{row_slug}/{panel_slug}.sh \\",
                "  --selector '{job=\"node\",instance=\"node-exporter:9100\"}' \\",
                "  --since 6h --step 5m",
                "```",
                "",
            ]
        )
    return "\n".join(lines)


def main() -> None:
    data = json.loads(CATALOG.read_text())
    rows = data["rows"]

    # проверка уникальности slug'ов
    for row in rows:
        slugs = [slugify(p["title"]) for p in row["panels"]]
        dup = {s for s in slugs if slugs.count(s) > 1}
        if dup:
            raise SystemExit(f"дубли slug в строке {row['index']}: {dup}")

    for row in rows:
        title = row["title"]
        ROW_SLUG_BY_TITLE[title] = ROW_SLUG[row["index"]]

    total = 0
    for row in rows:
        index = row["index"]
        if index in SKIP_ROWS:
            continue
        title = row["title"]
        slug = ROW_SLUG[index]
        row_dir = OUT / slug
        row_dir.mkdir(parents=True, exist_ok=True)

        for panel in row["panels"]:
            panel_slug = slugify(panel["title"])
            source = script_source(title, panel, panel_slug)
            path = row_dir / f"{panel_slug}.sh"
            path.write_text(source)
            path.chmod(0o755)
            total += 1

        (row_dir / "README.md").write_text(row_readme(index, title, slug, row["panels"]))

    print(f"сгенерировано скриптов: {total}")
    print(f"строк: {len(rows) - len(SKIP_ROWS)} + quick")


if __name__ == "__main__":
    main()
