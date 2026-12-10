#!/usr/bin/env python3
"""Render localized SECQUOIA-style SVG/PNG/WebP assets for the MINLP agent-swarms post.

Generates:
  - cover-{en,es,ru}.{svg,png,webp}               (1200x630)
  - methodology-{en,es,ru}.{svg,png,webp}         (1200x630, exact text synced with HTML)
  - topics-distribution-{en,es,ru}.{svg,png,webp} (1600x840, audited Table 7 data)
  - qoblib-spotlight-{en,es,ru}.{svg,png,webp}    (1600x880, audited QOBLIB PR #1/#2 data)
  - Optional border-stripped crops of Paper Figures 3 & 4 when --arxiv-page6 is provided.

Requires Python 3, Pillow, PyYAML, Matplotlib, NumPy, ImageMagick (convert),
and DejaVu Sans / DejaVu Sans Condensed (which cover Latin, Spanish, and Cyrillic).
"""
import argparse
import html
import re
import subprocess
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Patch
import numpy as np
from PIL import Image, ImageFont
import yaml

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/images/minlp-solver-agent-swarms"

BG = "#202122"
SURFACE = "#292a2b"
SURFACE_ALT = "#302d27"
GOLD = "#ceb888"
GOLD_BRIGHT = "#e2c68f"
IVORY = "#f4f0e8"
BODY_LIGHT = "#e5e3df"
MUTED = "#77766f"
RULE = "#625e55"

FONT_COND = Path("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf")
FONT_COND_BOLD = Path("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf")

# Audited Table 7 counts from the final arXiv paper (56 measured topics)
# Order: (both, one, off, not_merged)
MECH_KEYS = [
    "specialized",
    "certified_bound",
    "cutting_planes",
    "relaxation",
    "domain_red",
    "reformulation",
]
MECH_COUNTS = {
    "specialized":     (14, 3, 0, 10),  # 27
    "certified_bound": (7,  3, 0,  0),  # 10
    "cutting_planes":  (1,  3, 2,  2),  # 8
    "relaxation":      (6,  0, 1,  1),  # 8
    "domain_red":      (2,  0, 0,  0),  # 2
    "reformulation":   (1,  0, 0,  0),  # 1
}

NOV_KEYS = [
    "known",
    "new_result",
    "new_combo",
    "extension",
    "known_new_class",
]
NOV_COUNTS = {
    "known":           (15, 3, 2, 6),  # 26
    "new_result":      (9,  1, 0, 2),  # 12
    "new_combo":       (6,  2, 1, 2),  # 11
    "extension":       (1,  0, 0, 3),  # 4
    "known_new_class": (0,  3, 0, 0),  # 3
}

TOPICS_TEXT = {
    "en": {
        "suptitle": "56 measured MINLP topics across SCIP and Discopt",
        "left_title": "By primary solver mechanism",
        "right_title": "By novelty tier",
        "xlabel": "Topics",
        "footnote": "Source: Table 7 and Figure 2 of the preprint (40 topics enabled in at least one solver; 0 withdrawn for invalid math).\nAnother 27 unmeasured theoretical results with agent-checked proofs appear in Supplement B.",
        "outcomes": ["On in both", "On in one", "Merged off", "Not merged"],
        "mech": {
            "specialized": "Specialized exact algorithm",
            "certified_bound": "Certified bound",
            "cutting_planes": "Cutting planes",
            "relaxation": "Relaxation strengthening",
            "domain_red": "Domain reduction",
            "reformulation": "Reformulation",
        },
        "nov": {
            "known": "Known method",
            "new_result": "New result",
            "new_combo": "New combination",
            "extension": "Extension",
            "known_new_class": "Known method,\nnew model class",
        },
    },
    "es": {
        "suptitle": "56 temas medidos de MINLP en SCIP y Discopt",
        "left_title": "Por mecanismo principal",
        "right_title": "Por nivel de novedad",
        "xlabel": "Temas",
        "footnote": "Fuente: Tabla 7 y Figura 2 del manuscrito (40 temas activados en al menos un solucionador; 0 retirados por matemática inválida).\nOtros 27 resultados teóricos con demostraciones revisadas por agentes figuran en el Suplemento B.",
        "outcomes": ["Activo en ambos", "Activo en uno", "Incorporado apagado", "No incorporado"],
        "mech": {
            "specialized": "Algoritmo exacto\nespecializado",
            "certified_bound": "Cota certificada",
            "cutting_planes": "Planos cortantes",
            "relaxation": "Refuerzo de relajación",
            "domain_red": "Reducción de dominio",
            "reformulation": "Reformulación",
        },
        "nov": {
            "known": "Método conocido",
            "new_result": "Resultado nuevo",
            "new_combo": "Nueva combinación",
            "extension": "Extensión",
            "known_new_class": "Método conocido,\nnueva clase",
        },
    },
    "ru": {
        "suptitle": "56 измеренных тем MINLP в SCIP и Discopt",
        "left_title": "По основному механизму",
        "right_title": "По категории новизны",
        "xlabel": "Число тем",
        "footnote": "Источник: таблица 7 и рисунок 2 препринта (40 тем включены хотя бы в одном решателе; 0 отозвано из-за ошибок).\nЕщё 27 неизмеренных теоретических результатов с проверкой агентами приведены в Приложении B.",
        "outcomes": ["Вкл. в обоих", "Вкл. в одном", "Влит выкл.", "Не влит"],
        "mech": {
            "specialized": "Спец. точный алгоритм",
            "certified_bound": "Сертиф. оценка",
            "cutting_planes": "Отсекающие плоскости",
            "relaxation": "Усиление релаксации",
            "domain_red": "Сужение области",
            "reformulation": "Переформулировка",
        },
        "nov": {
            "known": "Известный метод",
            "new_result": "Новый результат",
            "new_combo": "Новая комбинация",
            "extension": "Расширение",
            "known_new_class": "Известный метод,\nновый класс",
        },
    },
}

QOBLIB_TEXT = {
    "en": {
        "suptitle": "Follow-up application to QOBLIB (separate from the MINLPLib preprint)",
        "left_title": "06-portfolio: certified optima",
        "left_xlabel": "Instances",
        "left_groups": [
            "a010 (64)\nGurobi 1 h (archived)",
            "a010 (64)\nTwin-Count DP (1.97 s)",
            "a050 (64)\nGurobi 1 h (archived)",
            "a050 (64)\nSpectral-Shift OA (PR #1)",
            "a200 l=1e-6 (8)\nPR #105 baseline",
            "a200 l=1e-6 (8)\nNet-Pos OA (PR #2)",
        ],
        "left_legend": ["Certified optimal", "Open (bound tightened)", "Open (baseline)"],
        "right_title": "07-independentset: Master LP bounds",
        "right_xlabel": "Certified upper bound on α(G) (log scale)",
        "right_legend": ["Archived 2 h Gurobi", "Exact int64 Master LP"],
        "footnote": "Sources: SECQUOIA/qubo-dp-qoblib REPORT.md, PR #1 (128 portfolio + 30 MIS), and PR #2 (224 extended portfolio). All 382 .sol files pass QOBLIB Rust checkers (0 errors).\nArchived Gurobi 12.0.1 baselines ran on separate Xeon Gold 6338 hardware; our runs used a single Intel Xeon w5-2565X workstation.",
        "sec_unit": "s",
    },
    "es": {
        "suptitle": "Seguimiento aplicado a QOBLIB (independiente del manuscrito de MINLPLib)",
        "left_title": "06-portfolio: óptimos certificados",
        "left_xlabel": "Instancias",
        "left_groups": [
            "a010 (64)\nGurobi 1 h (archivado)",
            "a010 (64)\nDP por conteos (1,97 s)",
            "a050 (64)\nGurobi 1 h (archivado)",
            "a050 (64)\nOA espectral (PR #1)",
            "a200 l=1e-6 (8)\nReferencia PR #105",
            "a200 l=1e-6 (8)\nOA pos. netas (PR #2)",
        ],
        "left_legend": ["Óptimo certificado", "Abierta (cota mejorada)", "Abierta (referencia)"],
        "right_title": "07-independentset: cotas LP maestro",
        "right_xlabel": "Cota superior certificada de α(G) (escala log.)",
        "right_legend": ["Gurobi 2 h (archivado)", "LP maestro int64"],
        "footnote": "Fuentes: REPORT.md, PR #1 (128 portafolio + 30 MIS) y PR #2 (224 portafolio extendido). Los 382 .sol pasan los verificadores Rust de QOBLIB (0 errores).\nLas referencias archivadas de Gurobi 12.0.1 corrieron en hardware Xeon Gold 6338 separado; nuestras corridas usaron una estación Intel Xeon w5-2565X.",
        "sec_unit": "s",
    },
    "ru": {
        "suptitle": "Последующее применение к QOBLIB (отдельно от препринта MINLPLib)",
        "left_title": "06-portfolio: сертиф. оптимумы",
        "left_xlabel": "Число задач",
        "left_groups": [
            "a010 (64)\nGurobi 1 ч (архив)",
            "a010 (64)\nDP по счётчикам (1,97 с)",
            "a050 (64)\nGurobi 1 ч (архив)",
            "a050 (64)\nСпектр. OA (PR #1)",
            "a200 l=1e-6 (8)\nБаза PR #105",
            "a200 l=1e-6 (8)\nOA чист. поз. (PR #2)",
        ],
        "left_legend": ["Сертифицирован", "Открыта (оценка усилена)", "Открыта (база)"],
        "right_title": "07-independentset: оценки мастер-LP",
        "right_xlabel": "Верхняя оценка α(G) (лог. шкала)",
        "right_legend": ["Gurobi 2 ч (архив)", "Мастер-LP int64"],
        "footnote": "Источники: REPORT.md, PR #1 (128 портфель + 30 MIS) и PR #2 (224 расшир. портфель). Все 382 файла .sol прошли валидаторы Rust QOBLIB (0 ошибок).\nАрхивные прогоны Gurobi 12.0.1 выполнялись на отдельном узле Xeon Gold 6338; наши прогоны — на рабочей станции Intel Xeon w5-2565X.",
        "sec_unit": "с",
    },
}


def wrap(text, font, max_width):
    words = text.split()
    lines, line = [], ""
    for word in words:
        candidate = f"{line} {word}".strip()
        if font.getlength(candidate) > max_width and line:
            lines.append(line)
            line = word
        else:
            line = candidate
    if line:
        lines.append(line)
    return lines


def svg_text_lines(lines, x, y, size, family="DejaVu Sans Condensed, sans-serif",
                   color=IVORY, leading=None, weight=None):
    leading = leading or size * 1.32
    w_attr = f' font-weight="{weight}"' if weight else ""
    return "\n".join(
        f'  <text x="{x}" y="{y + i * leading:g}" font-family="{family}" '
        f'font-size="{size}"{w_attr} fill="{color}">{html.escape(line)}</text>'
        for i, line in enumerate(lines)
    )


def export_svg_png_webp(name, svg_body, width=1200, height=630):
    svg_path = OUT / f"{name}.svg"
    png_path = OUT / f"{name}.png"
    webp_path = OUT / f"{name}.webp"
    svg_path.write_text(svg_body)
    subprocess.run(
        ["convert", "-background", BG, str(svg_path), "-strip", str(png_path)],
        check=True,
    )
    subprocess.run(
        ["convert", str(png_path), "-quality", "92", str(webp_path)],
        check=True,
    )


def render_covers():
    font_title = ImageFont.truetype(str(FONT_COND_BOLD), 50)
    font_sub = ImageFont.truetype(str(FONT_COND), 22)
    tags = {
        "en": "SCIP  ·  DISCOPT  ·  MINLPLIB",
        "es": "SCIP  ·  DISCOPT  ·  MINLPLIB",
        "ru": "SCIP  ·  DISCOPT  ·  MINLPLIB",
    }
    sublabels = {
        "en": "NEW MATHEMATICS  ·  PAIRED BENCHMARKS",
        "es": "MATEMÁTICA NUEVA  ·  PRUEBAS PAREADAS",
        "ru": "НОВАЯ МАТЕМАТИКА  ·  ПАРНЫЕ ТЕСТЫ",
    }
    for lang in ("en", "es", "ru"):
        page = ROOT / (
            "_posts/2026-12-09-minlp-solver-agent-swarms.md"
            if lang == "en"
            else f"articles/minlp-solver-agent-swarms/{lang}.md"
        )
        _, front, _ = page.read_text().split("---", 2)
        meta = yaml.safe_load(front)
        title_lines = wrap(meta["title"], font_title, 650)
        if len(title_lines) > 5:
            raise ValueError(f"{lang}: cover title wrapped into {len(title_lines)} lines")

        # Right-side clean geometric swarm -> solver graph -> verified badge artwork
        art = f"""
  <g fill="none" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
    <!-- Subtle outer panel -->
    <rect x="768" y="96" width="376" height="438" rx="20" fill="{SURFACE}" stroke="#3e3c36" stroke-width="1.5"/>
    <!-- Top row: 3 coordinated agent nodes -->
    <line x1="856" y1="168" x2="956" y2="168" stroke="{MUTED}" stroke-width="2"/>
    <line x1="956" y1="168" x2="1056" y2="168" stroke="{MUTED}" stroke-width="2"/>
    <path d="M 856 168 Q 956 122 1056 168" stroke="{GOLD}" stroke-width="2" stroke-dasharray="5 5"/>
    <circle cx="856" cy="168" r="24" fill="{SURFACE_ALT}" stroke="{GOLD}" stroke-width="2.5"/>
    <circle cx="956" cy="168" r="24" fill="{SURFACE_ALT}" stroke="{GOLD_BRIGHT}" stroke-width="2.8"/>
    <circle cx="1056" cy="168" r="24" fill="{SURFACE_ALT}" stroke="{GOLD}" stroke-width="2.5"/>
    <!-- Agent eyes -->
    <circle cx="849" cy="168" r="2.8" fill="{GOLD}" stroke="none"/>
    <circle cx="863" cy="168" r="2.8" fill="{GOLD}" stroke="none"/>
    <circle cx="949" cy="168" r="2.8" fill="{GOLD_BRIGHT}" stroke="none"/>
    <circle cx="963" cy="168" r="2.8" fill="{GOLD_BRIGHT}" stroke="none"/>
    <circle cx="1049" cy="168" r="2.8" fill="{GOLD}" stroke="none"/>
    <circle cx="1063" cy="168" r="2.8" fill="{GOLD}" stroke="none"/>
    <!-- Converging arrows to thin-level solver structure -->
    <path d="M 856 196 V 230 H 956 M 1056 196 V 230 H 956 M 956 196 V 252" stroke="{GOLD}" stroke-width="2"/>
    <path d="M 949 245 l 7 8 7 -8" stroke="{GOLD}" stroke-width="2"/>
    <!-- Middle: thin-level bipartite/layered graph + cutting-plane bar -->
    <rect x="810" y="264" width="292" height="122" rx="14" fill="{BG}" stroke="{GOLD}" stroke-width="2"/>
    <!-- Three vertical levels of nodes -->
    <line x1="858" y1="296" x2="956" y2="296" stroke="{MUTED}" stroke-width="1.8"/>
    <line x1="858" y1="296" x2="956" y2="325" stroke="{GOLD}" stroke-width="2.2"/>
    <line x1="858" y1="325" x2="956" y2="325" stroke="{MUTED}" stroke-width="1.8"/>
    <line x1="858" y1="325" x2="956" y2="354" stroke="{GOLD}" stroke-width="2.2"/>
    <line x1="858" y1="354" x2="956" y2="354" stroke="{MUTED}" stroke-width="1.8"/>
    <line x1="956" y1="296" x2="1054" y2="325" stroke="{GOLD}" stroke-width="2.2"/>
    <line x1="956" y1="325" x2="1054" y2="296" stroke="{MUTED}" stroke-width="1.8"/>
    <line x1="956" y1="325" x2="1054" y2="354" stroke="{MUTED}" stroke-width="1.8"/>
    <line x1="956" y1="354" x2="1054" y2="325" stroke="{GOLD}" stroke-width="2.2"/>
    <!-- Frontier dashed box -->
    <rect x="936" y="278" width="40" height="94" rx="10" stroke="{GOLD_BRIGHT}" stroke-width="1.8" stroke-dasharray="4 4"/>
    <!-- Nodes -->
    <circle cx="858" cy="296" r="7" fill="{SURFACE}" stroke="{IVORY}" stroke-width="2"/>
    <circle cx="858" cy="325" r="7" fill="{SURFACE}" stroke="{GOLD}" stroke-width="2"/>
    <circle cx="858" cy="354" r="7" fill="{SURFACE}" stroke="{IVORY}" stroke-width="2"/>
    <circle cx="956" cy="296" r="7" fill="{GOLD}" stroke="{GOLD}" stroke-width="2"/>
    <circle cx="956" cy="325" r="7" fill="{GOLD_BRIGHT}" stroke="{GOLD_BRIGHT}" stroke-width="2"/>
    <circle cx="956" cy="354" r="7" fill="{GOLD}" stroke="{GOLD}" stroke-width="2"/>
    <circle cx="1054" cy="296" r="7" fill="{SURFACE}" stroke="{IVORY}" stroke-width="2"/>
    <circle cx="1054" cy="325" r="7" fill="{SURFACE}" stroke="{GOLD}" stroke-width="2"/>
    <circle cx="1054" cy="354" r="7" fill="{SURFACE}" stroke="{IVORY}" stroke-width="2"/>
    <!-- Arrow down to verification shield -->
    <path d="M 956 388 V 418 m -7 -7 7 8 7 -8" stroke="{GOLD}" stroke-width="2"/>
    <!-- Verification checkmark badge -->
    <rect x="850" y="426" width="212" height="72" rx="14" fill="{SURFACE_ALT}" stroke="{GOLD_BRIGHT}" stroke-width="2.2"/>
    <circle cx="892" cy="462" r="18" fill="{BG}" stroke="{GOLD_BRIGHT}" stroke-width="2.4"/>
    <path d="M 884 462 l 6 6 12 -13" stroke="{GOLD_BRIGHT}" stroke-width="3"/>
    <line x1="926" y1="452" x2="1036" y2="452" stroke="{IVORY}" stroke-width="3"/>
    <line x1="926" y1="471" x2="1008" y2="471" stroke="{GOLD}" stroke-width="3"/>
  </g>"""

        y_sub = 165 + len(title_lines) * 64 + 24
        svg = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" '
            f'viewBox="0 0 1200 630" role="img" xml:lang="{lang}">\n'
            f'  <rect width="1200" height="630" fill="{BG}"/>\n'
            + svg_text_lines(["SECQUOIA  /  PURDUE"], 56, 76, 22, color=GOLD, weight="bold")
            + "\n"
            + svg_text_lines(title_lines, 56, 165, 50, color=IVORY, leading=64, weight="bold")
            + "\n"
            + f'  <line x1="56" y1="{y_sub - 14}" x2="148" y2="{y_sub - 14}" stroke="{GOLD}" stroke-width="2.5"/>\n'
            + svg_text_lines(wrap(sublabels[lang], font_sub, 660), 56, y_sub + 22, 20, color=GOLD_BRIGHT)
            + "\n"
            + svg_text_lines([tags[lang]], 56, 566, 20, color=MUTED, weight="bold")
            + "\n"
            + art
            + "\n</svg>\n"
        )
        export_svg_png_webp(f"cover-{lang}", svg)


def render_methodologies():
    font_h = ImageFont.truetype(str(FONT_COND_BOLD), 25)
    font_p = ImageFont.truetype(str(FONT_COND), 22)

    icons = [
        # Icon 01: theorem page + magnifying glass (propose, screen, prove)
        f"""<g transform="translate(152 24)" fill="none" stroke="{GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <path d="M 32 14 h 76 l 22 22 v 86 H 32 Z" fill="{SURFACE}"/>
      <path d="M 108 14 v 22 h 22"/>
      <path d="M 50 48 h 48 M 50 64 h 62 M 50 80 h 40 M 50 96 h 32"/>
      <circle cx="132" cy="88" r="24" fill="{SURFACE_ALT}" stroke="{GOLD_BRIGHT}"/>
      <path d="M 149 105 l 18 18" stroke="{GOLD_BRIGHT}" stroke-width="3.2"/>
      <path d="M 122 88 l 7 7 13 -14" stroke="{GOLD_BRIGHT}"/>
    </g>""",
        # Icon 02: two solver switches + cross-model cycle
        f"""<g transform="translate(544 24)" fill="none" stroke="{GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <rect x="18" y="20" width="84" height="36" rx="18" fill="{SURFACE}"/>
      <circle cx="84" cy="38" r="12" fill="{GOLD_BRIGHT}" stroke="none"/>
      <rect x="18" y="72" width="84" height="36" rx="18" fill="{SURFACE}"/>
      <circle cx="36" cy="90" r="12" fill="{MUTED}" stroke="none"/>
      <path d="M 118 38 Q 160 32 162 64 Q 160 96 118 90" stroke="{GOLD_BRIGHT}"/>
      <path d="M 126 32 l -8 6 9 5 M 126 96 l -8 -6 9 -5" stroke="{GOLD_BRIGHT}"/>
      <circle cx="162" cy="64" r="16" fill="{SURFACE_ALT}"/>
      <circle cx="157" cy="64" r="2" fill="{GOLD}" stroke="none"/>
      <circle cx="167" cy="64" r="2" fill="{GOLD}" stroke="none"/>
    </g>""",
        # Icon 03: paired benchmark bars + verified checkmark
        f"""<g transform="translate(936 24)" fill="none" stroke="{GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <path d="M 20 112 H 136 M 20 20 V 112" stroke="{RULE}"/>
      <rect x="34" y="64" width="18" height="48" rx="3" fill="{SURFACE_ALT}" stroke="{MUTED}"/>
      <rect x="56" y="34" width="18" height="78" rx="3" fill="{GOLD}" stroke="{GOLD}"/>
      <rect x="88" y="76" width="18" height="36" rx="3" fill="{SURFACE_ALT}" stroke="{MUTED}"/>
      <rect x="110" y="44" width="18" height="68" rx="3" fill="{GOLD_BRIGHT}" stroke="{GOLD_BRIGHT}"/>
      <circle cx="152" cy="40" r="20" fill="{SURFACE_ALT}" stroke="{GOLD_BRIGHT}"/>
      <path d="M 143 40 l 6 6 12 -13" stroke="{GOLD_BRIGHT}" stroke-width="3"/>
    </g>""",
    ]

    for lang in ("en", "es", "ru"):
        page = ROOT / (
            "_posts/2026-12-09-minlp-solver-agent-swarms.md"
            if lang == "en"
            else f"articles/minlp-solver-agent-swarms/{lang}.md"
        )
        _, front, body = page.read_text().split("---", 2)
        meta = yaml.safe_load(front)
        steps = re.findall(
            r'<li>\s*<span class="step-number"[^>]*>(.*?)</span>\s*<h3>(.*?)</h3>\s*<p>(.*?)</p>\s*</li>',
            body,
            re.S,
        )
        if len(steps) != 3:
            raise ValueError(f"{lang}: expected 3 methodology steps, got {len(steps)}")

        parts = [
            f'<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" '
            f'viewBox="0 0 1200 630" role="img" aria-labelledby="title" xml:lang="{lang}">',
            f'  <title id="title">{html.escape(meta["methodology_image_alt"])}</title>',
            f'  <rect width="1200" height="630" fill="{BG}"/>',
        ]
        xs = [48, 440, 832]
        for idx, (num, heading, para) in enumerate(steps):
            x = xs[idx]
            h_clean = html.unescape(" ".join(heading.split()))
            p_clean = html.unescape(" ".join(para.split()))
            h_lines = wrap(h_clean, font_h, 316)
            p_lines = wrap(p_clean, font_p, 316)
            if len(h_lines) > 3:
                raise ValueError(f"{lang} step {idx+1}: heading wrapped to {len(h_lines)} lines")
            if len(p_lines) > 8:
                raise ValueError(f"{lang} step {idx+1}: body wrapped to {len(p_lines)} lines")
            p_y = 228 + len(h_lines) * 34 + 26
            parts.append(f'  <g class="step" font-family="DejaVu Sans Condensed, sans-serif">')
            parts.append(f'    <text x="{x}" y="77" fill="{GOLD}" font-size="36" font-weight="bold">{html.escape(num.strip())}</text>')
            parts.append(f'    {icons[idx]}')
            parts.append(f'    <path d="M {x} 172 h 316" stroke="{RULE}"/>')
            for i, line in enumerate(h_lines):
                parts.append(f'    <text x="{x}" y="{228 + i * 34}" fill="{GOLD_BRIGHT}" font-size="25" font-weight="bold">{html.escape(line)}</text>')
            for i, line in enumerate(p_lines):
                parts.append(f'    <text x="{x}" y="{p_y + i * 32}" fill="{BODY_LIGHT}" font-size="22">{html.escape(line)}</text>')
            parts.append("  </g>")
            if idx < 2:
                ax = 384 + idx * 392
                parts.append(
                    f'  <path d="M {ax} 102 h 26 m -8 -7 l 8 7 -8 7" fill="none" '
                    f'stroke="{GOLD_BRIGHT}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>'
                )

        parts.append(
            f'  <text x="48" y="606" font-family="DejaVu Sans, sans-serif" font-size="14" '
            f'font-weight="bold" letter-spacing="3" fill="{GOLD}">SECQUOIA</text>'
        )
        parts.append("</svg>\n")
        export_svg_png_webp(f"methodology-{lang}", "\n".join(parts))


def render_topics_distribution():
    colors = ["#1f4e79", "#6495c5", "#c9972c", "#c6c2b8"]
    for lang, t in TOPICS_TEXT.items():
        with plt.rc_context({
            "font.family": "DejaVu Sans",
            "font.size": 12,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "svg.fonttype": "none",
            "svg.hashsalt": f"minlp-topics-{lang}",
        }):
            fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.0, 5.25), dpi=160)
            fig.patch.set_facecolor("white")

            # Left panel: by mechanism (reverse order so largest is on top)
            mech_order = list(MECH_KEYS)
            y1 = np.arange(len(mech_order))
            left1 = np.zeros(len(mech_order))
            for k in range(4):
                vals = np.array([MECH_COUNTS[m][k] for m in mech_order])
                ax1.barh(y1, vals, left=left1, height=0.62, color=colors[k], edgecolor="white", linewidth=0.8)
                left1 += vals
            for idx, m in enumerate(mech_order):
                tot = sum(MECH_COUNTS[m])
                ax1.text(tot + 0.5, idx, str(tot), va="center", ha="left", fontsize=11.5, fontweight="bold", color="#202122")
            ax1.set_yticks(y1)
            ax1.set_yticklabels([t["mech"][m] for m in mech_order], fontsize=11)
            ax1.invert_yaxis()
            ax1.set_xlim(0, 31.5)
            ax1.set_xlabel(t["xlabel"], fontsize=11.5, color="#333333")
            ax1.set_title(t["left_title"], fontsize=13.5, fontweight="bold", color="#202122", pad=12)
            ax1.grid(axis="x", alpha=0.22, linestyle="--")
            ax1.set_axisbelow(True)

            # Right panel: by novelty
            nov_order = list(NOV_KEYS)
            y2 = np.arange(len(nov_order))
            left2 = np.zeros(len(nov_order))
            for k in range(4):
                vals = np.array([NOV_COUNTS[n][k] for n in nov_order])
                ax2.barh(y2, vals, left=left2, height=0.62, color=colors[k], edgecolor="white", linewidth=0.8)
                left2 += vals
            for idx, n in enumerate(nov_order):
                tot = sum(NOV_COUNTS[n])
                ax2.text(tot + 0.5, idx, str(tot), va="center", ha="left", fontsize=11.5, fontweight="bold", color="#202122")
            ax2.set_yticks(y2)
            ax2.set_yticklabels([t["nov"][n] for n in nov_order], fontsize=11)
            ax2.invert_yaxis()
            ax2.set_xlim(0, 31.5)
            ax2.set_xlabel(t["xlabel"], fontsize=11.5, color="#333333")
            ax2.set_title(t["right_title"], fontsize=13.5, fontweight="bold", color="#202122", pad=12)
            ax2.grid(axis="x", alpha=0.22, linestyle="--")
            ax2.set_axisbelow(True)

            fig.suptitle(t["suptitle"], fontsize=15.0, fontweight="bold", color="#202122", y=0.96)
            handles = [Patch(facecolor=colors[k], label=t["outcomes"][k]) for k in range(4)]
            fig.legend(handles=handles, loc="lower center", ncol=4, frameon=False, fontsize=10.8, bbox_to_anchor=(0.52, 0.115))
            fig.text(0.5, 0.025, t["footnote"], ha="center", va="bottom", fontsize=8.6, color="#555555", linespacing=1.4)
            fig.subplots_adjust(left=0.24, right=0.97, top=0.82, bottom=0.28, wspace=0.52)

            stem = OUT / f"topics-distribution-{lang}"
            fig.savefig(stem.with_suffix(".png"), dpi=160, facecolor="white")
            fig.savefig(stem.with_suffix(".svg"), metadata={"Date": None})
            with Image.open(stem.with_suffix(".png")) as im:
                im.save(stem.with_suffix(".webp"), quality=95)
            plt.close(fig)


def render_qoblib_spotlight():
    # Audited data from REPORT.md, PR_BODY.md, PR_EXTENDED_BODY.md
    # Left panel: (proved_opt, open_tightened, open_baseline)
    left_rows = [
        (26, 0, 38),
        (64, 0,  0),
        (16, 0, 48),
        (24, 40, 0),
        (0,  0,  8),
        (8,  0,  0),
    ]
    left_notes = {
        "en": ["26/64", "64/64\n(all 38 closed)", "16/64", "24/64\n(+40 tightened)", "0/8", "8/8\n(new optima)"],
        "es": ["26/64", "64/64\n(38 cerradas)", "16/64", "24/64\n(+40 mejoradas)", "0/8", "8/8\n(nuevos ópt.)"],
        "ru": ["26/64", "64/64\n(все 38 закрыты)", "16/64", "24/64\n(+40 усилено)", "0/8", "8/8\n(впервые)"],
    }

    # Right panel: 07-independentset 4 strictly tightened open graphs
    mis_names = ["frb100-40\n(n=4,000)", "keller6\n(n=3,361)", "C4000-5\n(n=4,000)", "sorrell7\n(n=2,048)"]
    mis_gurobi = [328, 243, 4000, 268]
    mis_lp = [100, 63, 403, 237]
    mis_wall = [12.8, 36.8, 37.5, 24.0]

    for lang, t in QOBLIB_TEXT.items():
        with plt.rc_context({
            "font.family": "DejaVu Sans",
            "font.size": 11.0,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "svg.fonttype": "none",
            "svg.hashsalt": f"qoblib-spotlight-{lang}",
        }):
            fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.0, 5.5), dpi=160, gridspec_kw={"width_ratios": [1.08, 1.0]})
            fig.patch.set_facecolor("white")

            # Left panel: 06-portfolio
            y1 = np.array([0.0, 0.90, 2.20, 3.10, 4.40, 5.30])
            c_opt = "#1f4e79"
            c_tight = "#c9972c"
            c_open = "#d4d1c9"
            for i, (opt, tight, opn) in enumerate(left_rows):
                ax1.barh(y1[i], opt, height=0.60, color=c_opt, edgecolor="white", linewidth=0.8)
                if tight:
                    ax1.barh(y1[i], tight, left=opt, height=0.60, color=c_tight, edgecolor="white", linewidth=0.8)
                if opn:
                    ax1.barh(y1[i], opn, left=opt + tight, height=0.60, color=c_open, edgecolor="white", linewidth=0.8)
                tot = opt + tight + opn
                ax1.text(tot + 1.8, y1[i], left_notes[lang][i], va="center", ha="left", fontsize=9.0,
                         fontweight="bold" if i in (1, 3, 5) else "normal", color="#202122", linespacing=1.12)
            ax1.axhline(1.55, color="#e0ddd5", lw=1.0)
            ax1.axhline(3.75, color="#e0ddd5", lw=1.0)
            ax1.set_yticks(y1)
            ax1.set_yticklabels(t["left_groups"], fontsize=9.0)
            ax1.invert_yaxis()
            ax1.set_xlim(0, 102)
            ax1.set_xticks([0, 16, 32, 48, 64])
            ax1.set_xlabel(t["left_xlabel"], fontsize=10.2, color="#333333")
            ax1.set_title(t["left_title"], fontsize=11.6, fontweight="bold", color="#202122", pad=26)
            ax1.grid(axis="x", alpha=0.22, linestyle="--")
            ax1.set_axisbelow(True)
            ax1.legend(
                handles=[
                    Patch(facecolor=c_opt, label=t["left_legend"][0]),
                    Patch(facecolor=c_tight, label=t["left_legend"][1]),
                    Patch(facecolor=c_open, label=t["left_legend"][2]),
                ],
                loc="lower center",
                bbox_to_anchor=(0.45, 1.005),
                ncol=3,
                frameon=False,
                fontsize=8.2,
                handlelength=1.1,
                columnspacing=0.9,
            )

            # Right panel: 07-independentset certified Master LP vs 2h Gurobi
            y2 = np.arange(len(mis_names))
            h = 0.34
            ax2.barh(y2 - h / 2, mis_gurobi, height=h, color="#b8b4aa", edgecolor="white", linewidth=0.8, label=t["right_legend"][0])
            ax2.barh(y2 + h / 2, mis_lp, height=h, color="#1f4e79", edgecolor="white", linewidth=0.8, label=t["right_legend"][1])
            for i in range(len(mis_names)):
                ax2.text(mis_gurobi[i] * 1.15, y2[i] - h / 2, f"{mis_gurobi[i]:,}", va="center", ha="left", fontsize=9.0, color="#555555")
                wall_str = f"{mis_wall[i]:.1f}".replace(".", "," if lang in ("es", "ru") else ".")
                ax2.text(mis_lp[i] * 1.15, y2[i] + h / 2, f"{mis_lp[i]:,} ({wall_str} {t['sec_unit']})", va="center", ha="left", fontsize=9.0, fontweight="bold", color="#1f4e79")
            ax2.set_xscale("log")
            ax2.set_xlim(25, 22000)
            ax2.set_yticks(y2)
            ax2.set_yticklabels(mis_names, fontsize=9.2)
            ax2.invert_yaxis()
            ax2.set_xlabel(t["right_xlabel"], fontsize=10.0, color="#333333")
            ax2.set_title(t["right_title"], fontsize=11.4, fontweight="bold", color="#202122", pad=26, x=0.46)
            ax2.grid(axis="x", which="major", alpha=0.22, linestyle="--")
            ax2.set_axisbelow(True)
            ax2.legend(
                loc="lower center",
                bbox_to_anchor=(0.45, 1.005),
                ncol=2,
                frameon=False,
                fontsize=8.3,
                handlelength=1.1,
                columnspacing=0.9,
            )

            fig.suptitle(t["suptitle"], fontsize=13.6, fontweight="bold", color="#202122", y=0.965)
            fig.text(0.5, 0.02, t["footnote"], ha="center", va="bottom", fontsize=7.9, color="#555555", linespacing=1.4)
            fig.subplots_adjust(left=0.20, right=0.97, top=0.77, bottom=0.20, wspace=0.44)

            stem = OUT / f"qoblib-spotlight-{lang}"
            fig.savefig(stem.with_suffix(".png"), dpi=160, facecolor="white")
            fig.savefig(stem.with_suffix(".svg"), metadata={"Date": None})
            with Image.open(stem.with_suffix(".png")) as im:
                im.save(stem.with_suffix(".webp"), quality=95)
            plt.close(fig)


def crop_paper_figures(page6_png: Path):
    im = Image.open(page6_png).convert("RGB")
    pad = 28

    def save_crop(box, stem_name):
        crop = im.crop(box)
        canvas = Image.new("RGB", (crop.width + 2 * pad, crop.height + 2 * pad), (255, 255, 255))
        canvas.paste(crop, (pad, pad))
        png_path = OUT / f"{stem_name}.png"
        webp_path = OUT / f"{stem_name}.webp"
        canvas.save(png_path, optimize=True)
        canvas.save(webp_path, quality=95)
        print(f"Saved {stem_name}: {canvas.size[0]}x{canvas.size[1]}")

    # Exact border-stripped coordinates inside page 6 at 300 DPI
    save_crop((455, 275, 2094, 814), "minlplib-cactus")
    save_crop((455, 1003, 2094, 1947), "minlplib-scatter")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--arxiv-page6", type=Path, default=None,
                        help="300 DPI PNG of page 6 from the final arXiv PDF to crop Figures 3 and 4.")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    render_covers()
    render_methodologies()
    render_topics_distribution()
    render_qoblib_spotlight()
    if args.arxiv_page6:
        crop_paper_figures(args.arxiv_page6)
    print(f"All assets rendered to {OUT}")


if __name__ == "__main__":
    main()
