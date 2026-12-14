#!/usr/bin/env python3
"""Generate collapsible HTML topic catalogs for the MINLP solver blog post.

Reads the paper's auto-generated LaTeX catalogs and chapter/page maps from
minlp-agents-paper/generated/ and emits two accessible <details class="catalog-drawer">
tables linking directly to the hosted Supplement A and Supplement B PDFs.
"""
from __future__ import annotations

import argparse
import html
import re
from pathlib import Path

SUPP_A_URL = "https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf"
SUPP_B_URL = "https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf"


def parse_aux_chapters(aux_path: Path) -> dict[str, str]:
    """Map label (e.g. ch:boolean-exact) -> chapter number string (e.g. '38')."""
    out: dict[str, str] = {}
    pat = re.compile(r"^\\newlabel\{(ch:[^}]+)\}\{\{([^}]+)\}\{[^}]*\}")
    for line in aux_path.read_text(encoding="utf-8").splitlines():
        m = pat.match(line)
        if m:
            out[m.group(1)] = m.group(2)
    return out


def parse_supp_pages(supp_pages_path: Path) -> tuple[dict[str, str], dict[str, str]]:
    """Map label -> physical PDF page number for Supplement A and Supplement B."""
    pages_a: dict[str, str] = {}
    pages_b: dict[str, str] = {}
    pat = re.compile(
        r"^\\expandafter\\def\\csname (suppA|suppB):pg:(ch:[^\\]+)\\endcsname\{(\d+)\}"
    )
    for line in supp_pages_path.read_text(encoding="utf-8").splitlines():
        m = pat.match(line)
        if m:
            which, label, page = m.groups()
            if which == "suppA":
                pages_a[label] = page
            else:
                pages_b[label] = page
    return pages_a, pages_b


def unescape_tex(text: str) -> str:
    text = text.strip()
    replacements = [
        (r"\&", "&"),
        (r"\%", "%"),
        (r"\_", "_"),
        (r"\#", "#"),
        (r"\$", "$"),
        ("---", "—"),
        ("--", "–"),
        ("~", " "),
    ]
    for src, dst in replacements:
        text = text.replace(src, dst)
    return text


def parse_measured_catalog(tex_path: Path) -> list[tuple[str, list[dict[str, str]]]]:
    groups: list[tuple[str, list[dict[str, str]]]] = []
    cur_group: list[dict[str, str]] | None = None
    group_re = re.compile(r"\\multicolumn\{5\}\{.*?\}\{\\textit\{([^}]+)\}\}")
    row_re = re.compile(
        r"^\\quad\s+(.*?)\s+&\s+(.*?)\s+&\s+(.*?)\s+&\s+(.*?)\s+&\s+\\suppARef\{(ch:[^}]+)\}\{Ch\.\}\s*\\\\"
    )
    for line in tex_path.read_text(encoding="utf-8").splitlines():
        s = line.strip()
        gm = group_re.search(s)
        if gm:
            cur_group = []
            groups.append((unescape_tex(gm.group(1)), cur_group))
            continue
        rm = row_re.match(s)
        if rm and cur_group is not None:
            cur_group.append(
                {
                    "title": unescape_tex(rm.group(1)),
                    "novelty": unescape_tex(rm.group(2)),
                    "scip": unescape_tex(rm.group(3)),
                    "discopt": unescape_tex(rm.group(4)),
                    "label": rm.group(5),
                }
            )
    return groups


def parse_theory_catalog(tex_path: Path) -> list[tuple[str, list[dict[str, str]]]]:
    groups: list[tuple[str, list[dict[str, str]]]] = []
    cur_group: list[dict[str, str]] | None = None
    group_re = re.compile(r"\\multicolumn\{2\}\{.*?\}\{\\textit\{([^}]+)\}\}")
    row_re = re.compile(
        r"^\\quad\s+(.*?)\s+&\s+\\suppBRef\{(ch:[^}]+)\}\{Ch\.\}\s*\\\\"
    )
    for line in tex_path.read_text(encoding="utf-8").splitlines():
        s = line.strip()
        gm = group_re.search(s)
        if gm:
            cur_group = []
            groups.append((unescape_tex(gm.group(1)), cur_group))
            continue
        rm = row_re.match(s)
        if rm and cur_group is not None:
            cur_group.append(
                {
                    "title": unescape_tex(rm.group(1)),
                    "label": rm.group(2),
                }
            )
    return groups


I18N: dict[str, dict[str, object]] = {
    "en": {
        "measured_summary": "Measured solver topics ({n}, Supplement A)",
        "measured_aria": "Catalog of {n} measured MINLP solver topics",
        "measured_cols": ("Topic", "Novelty", "SCIP", "Discopt", "Supp. A"),
        "theory_summary": "Unmeasured theoretical results ({n}, Supplement B)",
        "theory_aria": "Catalog of {n} unmeasured theoretical results",
        "theory_cols": ("Proved result", "Supp. B"),
        "ch_prefix": "Ch.",
        "dash_aria": "Not implemented in this solver",
        "groups": {
            "Reformulation": "Reformulation",
            "Domain reduction": "Domain reduction",
            "Relaxation strengthening": "Relaxation strengthening",
            "Cutting planes": "Cutting planes",
            "Certified bound": "Certified bound",
            "Specialized exact algorithm": "Specialized exact algorithm",
        },
        "novelty": {
            "New result": "New result",
            "Extension": "Extension",
            "New combination": "New combination",
            "Known method, new model class": "Known method, new model class",
            "Known method": "Known method",
        },
        "status": {
            "on": "on",
            "off": "off",
            "not merged": "not merged",
        },
    },
    "es": {
        "measured_summary": "Temas medidos en solucionadores ({n}, Suplemento A)",
        "measured_aria": "Catálogo de {n} temas medidos en solucionadores MINLP",
        "measured_cols": ("Tema", "Novedad", "SCIP", "Discopt", "Supl. A"),
        "theory_summary": "Resultados teóricos no medidos ({n}, Suplemento B)",
        "theory_aria": "Catálogo de {n} resultados teóricos no medidos",
        "theory_cols": ("Resultado demostrado", "Supl. B"),
        "ch_prefix": "Cap.",
        "dash_aria": "No implementado en este solucionador",
        "groups": {
            "Reformulation": "Reformulación",
            "Domain reduction": "Reducción de dominio",
            "Relaxation strengthening": "Refuerzo de relajación",
            "Cutting planes": "Planos cortantes",
            "Certified bound": "Cota certificada",
            "Specialized exact algorithm": "Algoritmo exacto especializado",
        },
        "novelty": {
            "New result": "Resultado nuevo",
            "Extension": "Extensión",
            "New combination": "Nueva combinación",
            "Known method, new model class": "Método conocido, nueva clase",
            "Known method": "Método conocido",
        },
        "status": {
            "on": "activo",
            "off": "apagado",
            "not merged": "no integrado",
        },
    },
    "ru": {
        "measured_summary": "Проверенные темы в решателях ({n}, Приложение A)",
        "measured_aria": "Каталог {n} проверенных тем для решателей MINLP",
        "measured_cols": ("Тема", "Новизна", "SCIP", "Discopt", "Прил. A"),
        "theory_summary": "Нереализованные теоретические результаты ({n}, Приложение B)",
        "theory_aria": "Каталог {n} нереализованных теоретических результатов",
        "theory_cols": ("Доказанный результат", "Прил. B"),
        "ch_prefix": "Гл.",
        "dash_aria": "Не реализовано в этом решателе",
        "groups": {
            "Reformulation": "Переформулировка",
            "Domain reduction": "Сужение области",
            "Relaxation strengthening": "Усиление релаксации",
            "Cutting planes": "Отсекающие плоскости",
            "Certified bound": "Сертифицированная оценка",
            "Specialized exact algorithm": "Специализированный точный алгоритм",
        },
        "novelty": {
            "New result": "Новый результат",
            "Extension": "Расширение",
            "New combination": "Новая комбинация",
            "Known method, new model class": "Известный метод, новый класс",
            "Known method": "Известный метод",
        },
        "status": {
            "on": "вкл.",
            "off": "выкл.",
            "not merged": "не принят",
        },
    },
}


def render_status_cell(val: str, lang_cfg: dict[str, object]) -> str:
    if val == "–":
        dash_aria = html.escape(str(lang_cfg["dash_aria"]))
        return f'<span aria-hidden="true">–</span><span class="sr-only">{dash_aria}</span>'
    status_map: dict[str, str] = lang_cfg["status"]  # type: ignore[assignment]
    if val not in status_map:
        raise KeyError(f"Unmapped status label: {val!r}")
    return html.escape(status_map[val])


def render_html(paper_gen: Path, lang: str = "en") -> str:
    lang_cfg = I18N[lang]
    groups_map: dict[str, str] = lang_cfg["groups"]  # type: ignore[assignment]
    novelty_map: dict[str, str] = lang_cfg["novelty"]  # type: ignore[assignment]
    ch_prefix = str(lang_cfg["ch_prefix"])
    m_cols: tuple[str, str, str, str, str] = lang_cfg["measured_cols"]  # type: ignore[assignment]
    t_cols: tuple[str, str] = lang_cfg["theory_cols"]  # type: ignore[assignment]

    ch_a = parse_aux_chapters(paper_gen / "bench-main.aux")
    ch_b = parse_aux_chapters(paper_gen / "bench-theory.aux")
    pg_a, pg_b = parse_supp_pages(paper_gen / "supp-pages.tex")
    measured = parse_measured_catalog(paper_gen / "tab-measured-catalog.tex")
    theory = parse_theory_catalog(paper_gen / "tab-theory-catalog.tex")

    n_measured = sum(len(rows) for _, rows in measured)
    n_theory = sum(len(rows) for _, rows in theory)
    if n_measured != 56:
        raise ValueError(f"Expected 56 measured topics, got {n_measured}")
    if n_theory != 27:
        raise ValueError(f"Expected 27 unmeasured topics, got {n_theory}")

    lines: list[str] = []

    # Drawer 1: 56 measured topics (Supplement A)
    m_summary = str(lang_cfg["measured_summary"]).format(n=n_measured)
    m_aria = str(lang_cfg["measured_aria"]).format(n=n_measured)
    lines.append('<details class="catalog-drawer" id="catalog-measured">')
    lines.append(f"  <summary>{html.escape(m_summary)}</summary>")
    lines.append('  <div class="catalog-body">')
    lines.append(
        f'    <div class="catalog-scroll" role="region" aria-label="{html.escape(m_aria)}" tabindex="0">'
    )
    lines.append('      <table class="catalog-table catalog-measured-table">')
    lines.append("        <thead>")
    lines.append("          <tr>")
    for col in m_cols:
        lines.append(f'            <th scope="col">{html.escape(col)}</th>')
    lines.append("          </tr>")
    lines.append("        </thead>")
    title_attr = ' lang="en"' if lang != "en" else ""
    for group_name, rows in measured:
        if group_name not in groups_map:
            raise KeyError(f"Unmapped measured group: {group_name!r}")
        g_label = groups_map[group_name]
        lines.append("        <tbody>")
        lines.append(
            f'          <tr class="catalog-group"><th scope="rowgroup" colspan="5">{html.escape(g_label)}</th></tr>'
        )
        for r in rows:
            lbl = r["label"]
            ch_num = ch_a[lbl]
            pg_num = pg_a[lbl]
            href = f"{SUPP_A_URL}#page={pg_num}"
            if r["novelty"] not in novelty_map:
                raise KeyError(f"Unmapped novelty label: {r['novelty']!r}")
            nov_label = novelty_map[r["novelty"]]
            lines.append("          <tr>")
            lines.append(f'            <td{title_attr}>{html.escape(r["title"])}</td>')
            lines.append(f'            <td>{html.escape(nov_label)}</td>')
            lines.append(f'            <td class="status-cell">{render_status_cell(r["scip"], lang_cfg)}</td>')
            lines.append(f'            <td class="status-cell">{render_status_cell(r["discopt"], lang_cfg)}</td>')
            lines.append(
                f'            <td class="chapter-cell"><a href="{href}">{html.escape(ch_prefix)} {html.escape(ch_num)}</a></td>'
            )
            lines.append("          </tr>")
        lines.append("        </tbody>")
    lines.append("      </table>")
    lines.append("    </div>")
    lines.append("  </div>")
    lines.append("</details>")
    lines.append("")

    # Drawer 2: 27 unmeasured proved results (Supplement B)
    t_summary = str(lang_cfg["theory_summary"]).format(n=n_theory)
    t_aria = str(lang_cfg["theory_aria"]).format(n=n_theory)
    lines.append('<details class="catalog-drawer" id="catalog-theory">')
    lines.append(f"  <summary>{html.escape(t_summary)}</summary>")
    lines.append('  <div class="catalog-body">')
    lines.append(
        f'    <div class="catalog-scroll" role="region" aria-label="{html.escape(t_aria)}" tabindex="0">'
    )
    lines.append('      <table class="catalog-table catalog-theory-table">')
    lines.append("        <thead>")
    lines.append("          <tr>")
    for col in t_cols:
        lines.append(f'            <th scope="col">{html.escape(col)}</th>')
    lines.append("          </tr>")
    lines.append("        </thead>")
    for group_name, rows in theory:
        if group_name not in groups_map:
            raise KeyError(f"Unmapped theory group: {group_name!r}")
        g_label = groups_map[group_name]
        lines.append("        <tbody>")
        lines.append(
            f'          <tr class="catalog-group"><th scope="rowgroup" colspan="2">{html.escape(g_label)}</th></tr>'
        )
        for r in rows:
            lbl = r["label"]
            ch_num = ch_b[lbl]
            pg_num = pg_b[lbl]
            href = f"{SUPP_B_URL}#page={pg_num}"
            lines.append("          <tr>")
            lines.append(f'            <td{title_attr}>{html.escape(r["title"])}</td>')
            lines.append(
                f'            <td class="chapter-cell"><a href="{href}">{html.escape(ch_prefix)} {html.escape(ch_num)}</a></td>'
            )
            lines.append("          </tr>")
        lines.append("        </tbody>")
    lines.append("      </table>")
    lines.append("    </div>")
    lines.append("  </div>")
    lines.append("</details>")

    return "\n".join(lines) + "\n"


def main() -> None:
    default_paper_gen = Path(__file__).resolve().parents[2] / "minlp-agents-paper" / "generated"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--lang",
        choices=("en", "es", "ru"),
        default="en",
        help="Language for catalog headers, labels, and status text (default: en).",
    )
    parser.add_argument(
        "--paper-gen",
        type=Path,
        default=default_paper_gen,
        help="Path to minlp-agents-paper/generated/ (default: sibling checkout).",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=None,
        help="Optional output file path (prints to stdout if omitted).",
    )
    args = parser.parse_args()
    rendered = render_html(args.paper_gen, lang=args.lang)
    if args.out is not None:
        args.out.write_text(rendered, encoding="utf-8")
    else:
        print(rendered, end="")


if __name__ == "__main__":
    main()
