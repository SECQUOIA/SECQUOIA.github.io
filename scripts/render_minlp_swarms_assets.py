#!/usr/bin/env python3
"""Render localized SECQUOIA-style SVG/PNG/WebP assets for the MINLP agent-swarms post.

Generates:
  - cover-{en,es,ru}.{svg,png,webp}               (1200x630)
  - methodology-{en,es,ru}.{svg,png,webp}         (1200x630, exact text synced with HTML)
  - topics-distribution-{en,es,ru}.{svg,png,webp} (1600x680, audited Table 7 data)
  - qoblib-spotlight-{en,es,ru}.{svg,png,webp}    (1600x736, audited QOBLIB data)
  - minlplib-cactus-{en,es,ru}.{svg,png,webp}     (1632x656, when --cactus-from-bench is passed)

Example (all languages):
  python3 scripts/render_minlp_swarms_assets.py --langs en es ru --cactus-from-bench ../minlp-bench

Requires Python 3, Pillow, PyYAML, Matplotlib, NumPy, ImageMagick (convert),
and DejaVu Sans / DejaVu Sans Condensed (which cover Latin, Spanish, and Cyrillic).
"""
import argparse
import bisect
import csv
import html
import math
import re
import subprocess
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.patches import Patch
from matplotlib.ticker import FuncFormatter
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
TAG_LIGHT = "#a8a397"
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
        "suptitle": "",
        "left_title": "By solver mechanism",
        "right_title": "By novelty label",
        "xlabel": "Measured topics",
        "footnote": "",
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
        "suptitle": "",
        "left_title": "Por mecanismo",
        "right_title": "Por categoría de novedad",
        "xlabel": "Temas medidos",
        "footnote": "",
        "outcomes": ["Activo en ambos", "Activo en uno", "Integrado apagado", "No integrado"],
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
        "suptitle": "",
        "left_title": "По механизму",
        "right_title": "По категории новизны",
        "xlabel": "Проверенные темы",
        "footnote": "",
        "outcomes": ["Вкл. в обоих", "Вкл. в одном", "Выкл. по умолч.", "Не принят"],
        "mech": {
            "specialized": "Специализированный\nточный алгоритм",
            "certified_bound": "Сертифицированная\nоценка",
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
        "suptitle": "",
        "left_title": "Portfolio models: certified optima",
        "left_xlabel": "Models",
        "left_groups": [
            "10-asset (64)\nArchived 1 h baseline",
            "10-asset (64)\nExact DP (1.97 s)",
            "50-asset (64)\nArchived 1 h baseline",
            "50-asset (64)\nOA-MILP (HiGHS)",
            "200-asset, λ=1e-6 (8)\nQIcing (PR #105)",
            "200-asset, λ=1e-6 (8)\nOA-MILP (HiGHS)",
        ],
        "left_legend": ["Certified optimal", "Open (bound tightened)", "Open (prior)"],
        "right_title": "Independent-set graphs: upper bounds",
        "right_xlabel": "Upper bound on max independent set (log scale)",
        "right_legend": ["Archived 2 h baseline", "Certified LP bound"],
        "footnote": "",
        "sec_unit": "s",
    },
    "es": {
        "suptitle": "",
        "left_title": "Portafolios: óptimos certificados",
        "left_xlabel": "Modelos",
        "left_groups": [
            "10 activos (64)\nBase archivada (1 h)",
            "10 activos (64)\nPD exacta (1,97 s)",
            "50 activos (64)\nBase archivada (1 h)",
            "50 activos (64)\nOA-MILP (HiGHS)",
            "200 activos, λ=1e-6 (8)\nQIcing (PR #105)",
            "200 activos, λ=1e-6 (8)\nOA-MILP (HiGHS)",
        ],
        "left_legend": ["Óptimo certificado", "Abierto (cota mejorada)", "Abierto (previo)"],
        "right_title": "Grafos (conj. indep.): cotas superiores",
        "right_xlabel": "Cota sup. conj. indep. máx. (escala log.)",
        "right_legend": ["Base archivada (2 h)", "Cota LP certificada"],
        "footnote": "",
        "sec_unit": "s",
    },
    "ru": {
        "suptitle": "",
        "left_title": "Портфели: доказанные оптимумы",
        "left_xlabel": "Модели",
        "left_groups": [
            "10 активов (64)\nАрхив. база (1 ч)",
            "10 активов (64)\nТочное ДП (1,97 с)",
            "50 активов (64)\nАрхив. база (1 ч)",
            "50 активов (64)\nOA-MILP (HiGHS)",
            "200 активов, λ=1e-6 (8)\nQIcing (PR #105)",
            "200 активов, λ=1e-6 (8)\nOA-MILP (HiGHS)",
        ],
        "left_legend": ["Оптимум доказан", "Открыта (оценка усилена)", "Открыта (ранее)"],
        "right_title": "Графы (незав. множ.): верхние оценки",
        "right_xlabel": "Верхняя оценка макс. незав. множ. (лог.)",
        "right_legend": ["Архив. база (2 ч)", "Сертиф. оценка LP"],
        "footnote": "",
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


def clean_svg_trailing_whitespace(svg_path: Path):
    text = svg_path.read_text(encoding="utf-8")
    cleaned = re.sub(r"[ \t]+$", "", text, flags=re.M)
    svg_path.write_text(cleaned, encoding="utf-8")


def export_svg_png_webp(name, svg_body):
    svg_path = OUT / f"{name}.svg"
    png_path = OUT / f"{name}.png"
    webp_path = OUT / f"{name}.webp"
    svg_path.write_text(svg_body, encoding="utf-8")
    subprocess.run(
        ["convert", "-background", BG, str(svg_path), "-strip", str(png_path)],
        check=True,
    )
    subprocess.run(
        ["convert", str(png_path), "-quality", "92", str(webp_path)],
        check=True,
    )


def render_covers(langs=("en", "es", "ru")):
    font_title = ImageFont.truetype(str(FONT_COND_BOLD), 50)
    font_sub = ImageFont.truetype(str(FONT_COND), 20)
    tags = {
        "en": "MINLPLIB · PAIRED BENCHMARKS",
        "es": "MINLPLIB · PRUEBAS PAREADAS",
        "ru": "MINLPLIB · ПАРНЫЕ ТЕСТЫ",
    }
    sublabels = {
        "en": "TWO OPEN-SOURCE SOLVERS · SCIP & DISCOPT",
        "es": "DOS SOLUCIONADORES ABIERTOS · SCIP Y DISCOPT",
        "ru": "ДВА ОТКРЫТЫХ РЕШАТЕЛЯ · SCIP И DISCOPT",
    }
    for lang in langs:
        page = ROOT / (
            "_posts/2026-12-09-minlp-solver-agent-swarms.md"
            if lang == "en"
            else f"articles/minlp-solver-agent-swarms/{lang}.md"
        )
        _, front, _ = page.read_text(encoding="utf-8").split("---", 2)
        meta = yaml.safe_load(front)
        title_size = 50
        title_lines = wrap(meta["title"], font_title, 650)
        if len(title_lines) >= 4 or (len(title_lines) >= 3 and len(title_lines[-1].split()) == 1):
            for candidate_size in (46, 44):
                font_title_fit = ImageFont.truetype(str(FONT_COND_BOLD), candidate_size)
                fit_lines = wrap(meta["title"], font_title_fit, 650)
                if len(fit_lines) < len(title_lines):
                    title_size = candidate_size
                    title_lines = fit_lines
                    break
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

        leading = 60 if title_size < 50 else 64
        y_sub = 165 + len(title_lines) * leading + 24
        sub_lines = wrap(sublabels[lang], font_sub, 660)
        sub_bottom = y_sub + 22 + (len(sub_lines) - 1) * 26.4
        if sub_bottom > 534:
            raise ValueError(f"{lang}: cover subtitle bottom ({sub_bottom:.1f}) crowds tag")
        cover_alt = meta.get("social_image_alt") or meta["title"]
        svg = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" '
            f'viewBox="0 0 1200 630" role="img" aria-labelledby="cover-title" xml:lang="{lang}">\n'
            f'  <title id="cover-title">{html.escape(cover_alt)}</title>\n'
            f'  <rect width="1200" height="630" fill="{BG}"/>\n'
            + svg_text_lines(["SECQUOIA  /  PURDUE"], 56, 76, 22, color=GOLD, weight="bold")
            + "\n"
            + svg_text_lines(title_lines, 56, 165, title_size, color=IVORY, leading=leading, weight="bold")
            + "\n"
            + f'  <line x1="56" y1="{y_sub - 14}" x2="148" y2="{y_sub - 14}" stroke="{GOLD}" stroke-width="2.5"/>\n'
            + svg_text_lines(sub_lines, 56, y_sub + 22, 20, color=GOLD_BRIGHT)
            + "\n"
            + svg_text_lines([tags[lang]], 56, 566, 20, color=TAG_LIGHT, weight="bold")
            + "\n"
            + art
            + "\n</svg>\n"
        )
        export_svg_png_webp(f"cover-{lang}", svg)


def render_methodologies(langs=("en", "es", "ru")):
    font_h = ImageFont.truetype(str(FONT_COND_BOLD), 26)
    font_p = ImageFont.truetype(str(FONT_COND), 23)

    icons = [
        # Icon 01: theorem page + magnifying glass (propose, screen, prove)
        f"""<g transform="translate(152 44)" fill="none" stroke="{GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <path d="M 32 14 h 76 l 22 22 v 86 H 32 Z" fill="{SURFACE}"/>
      <path d="M 108 14 v 22 h 22"/>
      <path d="M 50 48 h 48 M 50 64 h 62 M 50 80 h 40 M 50 96 h 32"/>
      <circle cx="132" cy="88" r="24" fill="{SURFACE_ALT}" stroke="{GOLD_BRIGHT}"/>
      <path d="M 149 105 l 18 18" stroke="{GOLD_BRIGHT}" stroke-width="3.2"/>
      <path d="M 122 88 l 7 7 13 -14" stroke="{GOLD_BRIGHT}"/>
    </g>""",
        # Icon 02: two solver switches + cross-model cycle
        f"""<g transform="translate(544 44)" fill="none" stroke="{GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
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
        f"""<g transform="translate(936 44)" fill="none" stroke="{GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <path d="M 20 112 H 136 M 20 20 V 112" stroke="{RULE}"/>
      <rect x="34" y="64" width="18" height="48" rx="3" fill="{SURFACE_ALT}" stroke="{MUTED}"/>
      <rect x="56" y="34" width="18" height="78" rx="3" fill="{GOLD}" stroke="{GOLD}"/>
      <rect x="88" y="76" width="18" height="36" rx="3" fill="{SURFACE_ALT}" stroke="{MUTED}"/>
      <rect x="110" y="44" width="18" height="68" rx="3" fill="{GOLD_BRIGHT}" stroke="{GOLD_BRIGHT}"/>
      <circle cx="152" cy="40" r="20" fill="{SURFACE_ALT}" stroke="{GOLD_BRIGHT}"/>
      <path d="M 143 40 l 6 6 12 -13" stroke="{GOLD_BRIGHT}" stroke-width="3"/>
    </g>""",
    ]

    for lang in langs:
        page = ROOT / (
            "_posts/2026-12-09-minlp-solver-agent-swarms.md"
            if lang == "en"
            else f"articles/minlp-solver-agent-swarms/{lang}.md"
        )
        _, front, body = page.read_text(encoding="utf-8").split("---", 2)
        meta = yaml.safe_load(front)
        steps = re.findall(
            r'<li>\s*<span class="step-number"[^>]*>(.*?)</span>\s*<h3>(.*?)</h3>\s*<p>(.*?)</p>\s*</li>',
            body,
            re.S,
        )
        if len(steps) != 3:
            raise ValueError(f"{lang}: expected 3 methodology steps, got {len(steps)}")

        parsed_steps = []
        for idx, (num, heading, para) in enumerate(steps):
            h_clean = html.unescape(" ".join(re.sub(r"<[^>]+>", "", heading).split()))
            p_clean = html.unescape(" ".join(re.sub(r"<[^>]+>", "", para).split()))
            h_lines = wrap(h_clean, font_h, 316)
            p_lines = wrap(p_clean, font_p, 316)
            if len(h_lines) > 3:
                raise ValueError(f"{lang} step {idx+1}: heading wrapped to {len(h_lines)} lines")
            parsed_steps.append((num.strip(), h_lines, p_lines))

        max_h_lines = max(len(h_lines) for _, h_lines, _ in parsed_steps)
        h_y = 262
        p_y = h_y + max_h_lines * 36 + 24
        for idx, (_, _, p_lines) in enumerate(parsed_steps):
            last_baseline = p_y + (len(p_lines) - 1) * 36
            if last_baseline > 568:
                raise ValueError(
                    f"{lang} step {idx+1}: body bottom baseline ({last_baseline}) crowds SECQUOIA footer at y=592"
                )

        parts = [
            f'<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" '
            f'viewBox="0 0 1200 630" role="img" aria-labelledby="title" xml:lang="{lang}">',
            f'  <title id="title">{html.escape(meta["methodology_image_alt"])}</title>',
            f'  <rect width="1200" height="630" fill="{BG}"/>',
        ]
        xs = [48, 440, 832]
        for idx, (num, h_lines, p_lines) in enumerate(parsed_steps):
            x = xs[idx]
            parts.append(f'  <g class="step" font-family="DejaVu Sans Condensed, sans-serif">')
            parts.append(f'    <text x="{x}" y="98" fill="{GOLD}" font-size="38" font-weight="bold">{html.escape(num)}</text>')
            parts.append(f'    {icons[idx]}')
            parts.append(f'    <path d="M {x} 204 h 316" stroke="{RULE}"/>')
            for i, line in enumerate(h_lines):
                parts.append(f'    <text x="{x}" y="{h_y + i * 36}" fill="{GOLD_BRIGHT}" font-size="26" font-weight="bold">{html.escape(line)}</text>')
            for i, line in enumerate(p_lines):
                parts.append(f'    <text x="{x}" y="{p_y + i * 36}" fill="{BODY_LIGHT}" font-size="23">{html.escape(line)}</text>')
            parts.append("  </g>")
            if idx < 2:
                ax = 384 + idx * 392
                parts.append(
                    f'  <path d="M {ax} 122 h 26 m -8 -7 l 8 7 -8 7" fill="none" '
                    f'stroke="{GOLD_BRIGHT}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>'
                )

        parts.append(
            f'  <text x="48" y="592" font-family="DejaVu Sans, sans-serif" font-size="14" '
            f'font-weight="bold" letter-spacing="3" fill="{GOLD}">SECQUOIA</text>'
        )
        parts.append("</svg>\n")
        export_svg_png_webp(f"methodology-{lang}", "\n".join(parts))


def render_topics_distribution(langs=("en", "es", "ru")):
    colors = ["#1f4e79", "#5c8ec0", "#b28019", "#8a867c"]
    for lang in langs:
        t = TOPICS_TEXT[lang]
        has_header = bool(t["suptitle"])
        has_footer = bool(t["footnote"])
        height = 5.25 if (has_header or has_footer) else 4.25
        with plt.rc_context({
            "font.family": "DejaVu Sans",
            "font.size": 12,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "svg.fonttype": "none",
            "svg.hashsalt": f"minlp-topics-{lang}",
        }):
            fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.0, height), dpi=160)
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
            ax1.set_yticklabels([t["mech"][m] for m in mech_order], fontsize=11.2)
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
            ax2.set_yticklabels([t["nov"][n] for n in nov_order], fontsize=11.2)
            ax2.invert_yaxis()
            ax2.set_xlim(0, 31.5)
            ax2.set_xlabel(t["xlabel"], fontsize=11.5, color="#333333")
            ax2.set_title(t["right_title"], fontsize=13.5, fontweight="bold", color="#202122", pad=12)
            ax2.grid(axis="x", alpha=0.22, linestyle="--")
            ax2.set_axisbelow(True)

            handles = [Patch(facecolor=colors[k], label=t["outcomes"][k]) for k in range(4)]
            if has_header:
                fig.suptitle(t["suptitle"], fontsize=15.0, fontweight="bold", color="#202122", y=0.96)
            if has_footer:
                fig.legend(handles=handles, loc="lower center", ncol=4, frameon=False, fontsize=10.8, bbox_to_anchor=(0.52, 0.115))
                fig.text(0.5, 0.025, t["footnote"], ha="center", va="bottom", fontsize=8.6, color="#555555", linespacing=1.4)
                fig.subplots_adjust(left=0.24, right=0.97, top=0.82, bottom=0.28, wspace=0.52)
            else:
                fig.legend(handles=handles, loc="lower center", ncol=4, frameon=False, fontsize=11.2, bbox_to_anchor=(0.52, 0.02))
                fig.subplots_adjust(left=0.24, right=0.97, top=0.88, bottom=0.23, wspace=0.58)

            stem = OUT / f"topics-distribution-{lang}"
            fig.savefig(stem.with_suffix(".png"), dpi=160, facecolor="white")
            fig.savefig(stem.with_suffix(".svg"), metadata={"Date": None})
            clean_svg_trailing_whitespace(stem.with_suffix(".svg"))
            with Image.open(stem.with_suffix(".png")) as im:
                im.save(stem.with_suffix(".webp"), quality=95)
            plt.close(fig)


def render_qoblib_spotlight(langs=("en", "es", "ru")):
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
        "es": ["26/64", "64/64\n(los 38 cerrados)", "16/64", "24/64\n(+40 mejorados)", "0/8", "8/8\n(nuevos óptimos)"],
        "ru": ["26/64", "64/64\n(все 38 закрыты)", "16/64", "24/64\n(+40 с усил. оц.)", "0/8", "8/8\n(новые оптимумы)"],
    }

    # Right panel: 07-independentset 4 strictly tightened open graphs
    mis_base = [("frb100-40", 4000), ("keller6", 3361), ("C4000-5", 4000), ("sorrell7", 2048)]
    mis_gurobi = [328, 243, 4000, 268]
    mis_lp = [100, 63, 403, 237]
    mis_wall = [12.8, 36.8, 37.5, 24.0]
    thousands_sep = {"en": ",", "es": ".", "ru": " "}

    for lang in langs:
        t = QOBLIB_TEXT[lang]
        tsep = thousands_sep[lang]

        def fmt_int(v, sep=tsep, cur_lang=lang):
            v = int(v)
            min_group = 10000 if cur_lang == "ru" else 1000
            if v < min_group:
                return str(v)
            return f"{v:,}".replace(",", sep)

        mis_names = [f"{nm}\n(n={fmt_int(nv)})" for nm, nv in mis_base]
        has_header = bool(t["suptitle"])
        has_footer = bool(t["footnote"])
        height = 5.5 if (has_header or has_footer) else 4.6
        with plt.rc_context({
            "font.family": "DejaVu Sans",
            "font.size": 11.0,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "svg.fonttype": "none",
            "svg.hashsalt": f"qoblib-spotlight-{lang}",
        }):
            fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.0, height), dpi=160, gridspec_kw={"width_ratios": [1.08, 1.0]})
            fig.patch.set_facecolor("white")

            # Left panel: 06-portfolio
            y1 = np.array([0.0, 0.90, 2.20, 3.10, 4.40, 5.30])
            c_opt = "#1f4e79"
            c_tight = "#b28019"
            c_open = "#8a867c"
            for i, (opt, tight, opn) in enumerate(left_rows):
                ax1.barh(y1[i], opt, height=0.60, color=c_opt, edgecolor="white", linewidth=0.8)
                if tight:
                    ax1.barh(y1[i], tight, left=opt, height=0.60, color=c_tight, edgecolor="white", linewidth=0.8)
                if opn:
                    ax1.barh(y1[i], opn, left=opt + tight, height=0.60, color=c_open, edgecolor="white", linewidth=0.8)
                tot = opt + tight + opn
                ax1.text(tot + 1.8, y1[i], left_notes[lang][i], va="center", ha="left", fontsize=9.1,
                         fontweight="bold" if i in (1, 3, 5) else "normal", color="#202122", linespacing=1.12)
            ax1.axhline(1.55, color="#dedad0", lw=1.0)
            ax1.axhline(3.75, color="#dedad0", lw=1.0)
            ax1.set_yticks(y1)
            ax1.set_yticklabels(t["left_groups"], fontsize=9.1)
            ax1.invert_yaxis()
            ax1.set_xlim(0, 102)
            ax1.set_xticks([0, 16, 32, 48, 64])
            ax1.spines["bottom"].set_bounds(0, 64)
            ax1.set_xlabel(t["left_xlabel"], fontsize=10.4, color="#333333")
            ax1.xaxis.set_label_coords(32 / 102, -0.105)
            ax1.set_title(t["left_title"], fontsize=11.5, fontweight="bold", color="#202122", pad=28, x=0.45)
            ax1.grid(axis="x", alpha=0.22, linestyle="--")
            ax1.set_axisbelow(True)
            ax1.legend(
                handles=[
                    Patch(facecolor=c_opt, label=t["left_legend"][0]),
                    Patch(facecolor=c_tight, label=t["left_legend"][1]),
                    Patch(facecolor=c_open, label=t["left_legend"][2]),
                ],
                loc="lower center",
                bbox_to_anchor=(0.46, 1.01),
                ncol=3,
                frameon=False,
                fontsize=8.6,
                handlelength=1.0,
                handletextpad=0.4,
                columnspacing=0.75,
            )

            # Right panel: 07-independentset paired-dot dumbbell plot on log scale
            y2 = np.arange(len(mis_names))
            for i in range(len(mis_names)):
                ax2.plot(
                    [mis_lp[i], mis_gurobi[i]],
                    [y2[i], y2[i]],
                    color="#969186",
                    linewidth=2.2,
                    zorder=2,
                )
            ax2.scatter(
                mis_gurobi,
                y2,
                s=54,
                marker="D",
                facecolor="white",
                edgecolor="#6b6860",
                linewidth=1.9,
                zorder=3,
            )
            ax2.scatter(
                mis_lp,
                y2,
                s=62,
                marker="o",
                facecolor="#1f4e79",
                edgecolor="#1f4e79",
                linewidth=1.0,
                zorder=4,
            )
            for i in range(len(mis_names)):
                wall_str = f"{mis_wall[i]:.1f}".replace(".", "," if lang in ("es", "ru") else ".")
                ax2.text(
                    mis_lp[i] / 1.28,
                    y2[i],
                    f"{fmt_int(mis_lp[i])}\n({wall_str} {t['sec_unit']})",
                    va="center",
                    ha="right",
                    fontsize=8.8,
                    fontweight="bold",
                    color="#1f4e79",
                    linespacing=1.1,
                )
                ax2.text(
                    mis_gurobi[i] * 1.28,
                    y2[i],
                    fmt_int(mis_gurobi[i]),
                    va="center",
                    ha="left",
                    fontsize=9.1,
                    color="#555555",
                )
            ax2.set_xscale("log")
            ax2.set_xlim(8.5, 16000)
            ax2.set_xticks([30, 100, 300, 1000, 4000])
            ax2.xaxis.set_major_formatter(FuncFormatter(lambda x, _: fmt_int(x)))
            ax2.set_yticks(y2)
            ax2.set_yticklabels(mis_names, fontsize=9.3)
            ax2.set_ylim(-0.55, len(mis_names) - 0.45)
            ax2.invert_yaxis()
            ax2.set_xlabel(t["right_xlabel"], fontsize=10.0, color="#333333")
            ax2.set_title(t["right_title"], fontsize=11.4, fontweight="bold", color="#202122", pad=28, x=0.44)
            ax2.grid(axis="x", which="major", alpha=0.22, linestyle="--")
            ax2.set_axisbelow(True)
            ax2.legend(
                handles=[
                    Line2D([0], [0], marker="D", color="none", markerfacecolor="white",
                           markeredgecolor="#6b6860", markeredgewidth=2.0, markersize=7.0,
                           label=t["right_legend"][0]),
                    Line2D([0], [0], marker="o", color="none", markerfacecolor="#1f4e79",
                           markeredgecolor="#1f4e79", markersize=7.5,
                           label=t["right_legend"][1]),
                ],
                loc="lower center",
                bbox_to_anchor=(0.48, 1.01),
                ncol=2,
                frameon=False,
                fontsize=8.8,
                handletextpad=0.35,
                columnspacing=0.9,
            )

            if has_header:
                fig.suptitle(t["suptitle"], fontsize=13.6, fontweight="bold", color="#202122", y=0.965)
            if has_footer:
                fig.text(0.5, 0.02, t["footnote"], ha="center", va="bottom", fontsize=7.9, color="#555555", linespacing=1.4)
                fig.subplots_adjust(left=0.22, right=0.95, top=0.77, bottom=0.20, wspace=0.46)
            else:
                fig.subplots_adjust(left=0.22, right=0.95, top=0.81, bottom=0.14, wspace=0.46)

            stem = OUT / f"qoblib-spotlight-{lang}"
            fig.savefig(stem.with_suffix(".png"), dpi=160, facecolor="white")
            fig.savefig(stem.with_suffix(".svg"), metadata={"Date": None})
            clean_svg_trailing_whitespace(stem.with_suffix(".svg"))
            with Image.open(stem.with_suffix(".png")) as im:
                im.save(stem.with_suffix(".webp"), quality=95)
            plt.close(fig)


CACTUS_TEXT = {
    "en": {
        "xlabel": "Wall-clock time (s, log scale)",
        "ylabel": "Models solved (of 1,609)",
        "limit": "600 s solver limit",
        "thousands": ",",
        "decimal": ".",
    },
    "es": {
        "xlabel": "Tiempo de reloj (s, escala log.)",
        "ylabel": "Modelos resueltos (de 1.609)",
        "limit": "Límite de 600 s",
        "thousands": ".",
        "decimal": ",",
    },
    "ru": {
        "xlabel": "Время решения (с, лог. шкала)",
        "ylabel": "Решённые модели (из 1609)",
        "limit": "Лимит решателя 600 с",
        "thousands": " ",
        "decimal": ",",
    },
}


def render_minlplib_cactus(bench_root: Path, langs=("en", "es", "ru")):
    """Render clean sans-serif 600 s solved-over-time charts from minlp-bench final runs."""
    runs = [
        ("SCIP", bench_root / "report/data/scip-final/47637501739/instances.csv"),
        ("Discopt", bench_root / "report/data/discopt-final/47695379761/instances.csv"),
    ]
    limit = 600.0
    finished_classes = {"solved", "unverified"}

    parsed_runs = []
    for solver, csv_path in runs:
        if not csv_path.is_file():
            raise FileNotFoundError(f"Expected minlp-bench CSV at {csv_path}")
        with csv_path.open(encoding="utf-8", newline="") as fh:
            rows = list(csv.DictReader(fh))
        base_times = sorted(
            float(r["base_time"]) for r in rows if r["base_class"] in finished_classes
        )
        cand_times = sorted(
            float(r["cand_time"]) for r in rows if r["cand_class"] in finished_classes
        )
        if not base_times or not cand_times:
            raise ValueError(f"No solved rows found in {csv_path}")
        parsed_runs.append((solver, base_times, cand_times))

    for lang in langs:
        ct = CACTUS_TEXT[lang]
        tsep = ct["thousands"]
        dsep = ct["decimal"]

        def fmt_y(y, _pos, sep=tsep, cur_lang=lang):
            v = int(y)
            min_group = 10000 if cur_lang == "ru" else 1000
            if v < min_group:
                return str(v)
            return f"{v:,}".replace(",", sep)

        def fmt_x(x, _pos, dec=dsep):
            return f"{x:g}".replace(".", dec)

        with plt.rc_context({
            "font.family": "DejaVu Sans",
            "font.size": 11.5,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "svg.fonttype": "none",
            "svg.hashsalt": f"minlp-cactus-{lang}",
        }):
            fig, axes = plt.subplots(1, 2, figsize=(10.2, 4.1), dpi=160, sharey=True)
            fig.patch.set_facecolor("white")

            for idx, (solver, base_times, cand_times) in enumerate(parsed_runs):
                ax = axes[idx]
                first_t = min(base_times[0], cand_times[0])
                start = 10 ** math.floor(math.log10(max(first_t, 1e-2)))
                end = limit * 1.15

                for times, label, color, ls, lw, zo in (
                    (base_times, f"{solver}-base ({len(base_times)})", "#d96b27", (0, (5, 2.5)), 2.2, 3),
                    (cand_times, f"{solver}-final ({len(cand_times)})", "#1f4e79", "-", 2.6, 2),
                ):
                    plotted = [min(t, limit) for t in times]
                    xs = [start, *plotted, limit]
                    ys = [bisect.bisect_right(plotted, x) for x in xs]
                    ax.step(xs, ys, where="post", label=label, color=color, linestyle=ls, linewidth=lw, zorder=zo)

                ax.axvline(limit, color="#77766f", linewidth=1.0, linestyle=":", zorder=1)
                ax.text(
                    limit * 0.88,
                    0.04,
                    ct["limit"],
                    transform=ax.get_xaxis_transform(),
                    ha="right",
                    va="bottom",
                    rotation=90,
                    color="#555555",
                    fontsize=9.0,
                )
                ax.set_xscale("log")
                ax.xaxis.set_major_formatter(FuncFormatter(fmt_x))
                ax.set_xlim(start, end)
                ax.set_ylim(0, 1100)
                ax.set_yticks([0, 200, 400, 600, 800, 1000])
                ax.yaxis.set_major_formatter(FuncFormatter(fmt_y))
                ax.set_title(solver, fontsize=13.5, fontweight="bold", color="#202122", pad=10)
                ax.set_xlabel(ct["xlabel"], fontsize=11.0, color="#333333")
                if idx == 0:
                    ax.set_ylabel(ct["ylabel"], fontsize=11.0, color="#333333")
                else:
                    ax.tick_params(axis="y", labelleft=True)
                ax.grid(True, alpha=0.25, linestyle="--")
                ax.set_axisbelow(True)
                ax.legend(loc="upper left", frameon=False, fontsize=10.5)

            fig.subplots_adjust(left=0.09, right=0.98, top=0.88, bottom=0.17, wspace=0.21)
            stem = OUT / f"minlplib-cactus-{lang}"
            fig.savefig(stem.with_suffix(".png"), dpi=160, facecolor="white")
            fig.savefig(stem.with_suffix(".svg"), metadata={"Date": None})
            clean_svg_trailing_whitespace(stem.with_suffix(".svg"))
            with Image.open(stem.with_suffix(".png")) as im:
                im.save(stem.with_suffix(".webp"), quality=95)
            plt.close(fig)
            print(f"Rendered {stem.name} directly from {bench_root}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--langs",
        nargs="+",
        choices=("en", "es", "ru"),
        default=["en", "es", "ru"],
        help="Languages to render (default: en es ru).",
    )
    parser.add_argument(
        "--cactus-from-bench",
        type=Path,
        default=None,
        help="Path to minlp-bench repo to render minlplib-cactus-<lang> directly from final 600 s CSVs.",
    )
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    render_covers(args.langs)
    render_methodologies(args.langs)
    render_topics_distribution(args.langs)
    render_qoblib_spotlight(args.langs)
    if args.cactus_from_bench:
        render_minlplib_cactus(args.cactus_from_bench, args.langs)
    print(f"All assets rendered to {OUT}")


if __name__ == "__main__":
    main()
