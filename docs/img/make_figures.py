#!/usr/bin/env python3
"""Draw docs/img/cpu.png and docs/img/frame.png from figures.json.

python3 docs/img/make_figures.py
"""
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = Path(__file__).resolve().parent
D = json.loads((HERE / "figures.json").read_text(encoding="utf-8"))

# Palette shared by all repos. OURS = our result; STOCK = baseline.
OURS, OURS_LIGHT, OURS_PALE = "#f47230", "#f9a77e", "#fcd3be"
STOCK, STOCK_DARK = "#8c8c8c", "#555555"
BLUE, SKY, GREEN, PURPLE = "#0072b2", "#56b4e9", "#009e73", "#cc79a7"
INK, MUTED = "#222222", "#666666"

plt.rcParams.update({
    "font.size": 11, "axes.titlesize": 12, "axes.labelsize": 11,
    "axes.edgecolor": "#cccccc", "axes.labelcolor": MUTED, "text.color": INK,
    "xtick.color": MUTED, "ytick.color": INK, "figure.dpi": 150, "savefig.dpi": 150,
    "axes.spines.top": False, "axes.spines.right": False, "axes.spines.left": False,
    "font.family": "DejaVu Sans",
})


def clean(ax, grid="x"):
    ax.grid(axis=grid, color="#e6e6e6", lw=0.8)
    ax.set_axisbelow(True)
    ax.tick_params(length=0)


def finish(fig, name, source, y=-0.06):
    fig.text(0.01, y, source, fontsize=8.5, color=MUTED, ha="left", va="top")
    fig.savefig(HERE / name, bbox_inches="tight", pad_inches=0.2, facecolor="white")
    plt.close(fig)

from matplotlib.patches import Rectangle

c = D["cpu"]
fig, ax = plt.subplots(figsize=(8.6, 2.4))
y = range(len(c["pct"]))
ax.barh(list(y), c["pct"], color=[STOCK, OURS_LIGHT, OURS], height=0.62)
ax.set_yticks(list(y), c["labels"])
ax.invert_yaxis()
for i, v in zip(y, c["pct"]):
    ax.text(v + 0.04, i, f"{v:g} %", va="center")
ax.set_xlim(0, 3.7)
ax.set_xlabel("CPU, % of one core")
ax.set_title("The same little display for less than a quarter of the CPU", loc="left")
clean(ax)
finish(fig, "cpu.png", "docs/resource-usage.md. Vendor app: average over 34.4 h. JonsPanel: older .NET 8 build, steady state, PC 70-90 % busy.", y=-0.1)

FILL = {"hdr": "#dddddd", "cpu": OURS_PALE, "gpu": "#cfe8f7", "fan": "#cdeee2",
        "time": "#f1dbe9", "ram": "#fff0b3", "ui": "#ececec", "unit": "#ffffff", "pad": "#fafafa"}
NAME = {"hdr": "header", "cpu": "CPU", "gpu": "GPU", "fan": "fans", "time": "clock",
        "ram": "RAM", "ui": "display settings", "unit": "unit flag"}
cells = D["frame"]["bytes"] + [["pad", "0"]] * (64 - len(D["frame"]["bytes"]))
fig, ax = plt.subplots(figsize=(9, 5.6))
for i, (group, label) in enumerate(cells):
    r, col = divmod(i, 8)
    ax.add_patch(Rectangle((col, r), 1, 1, facecolor=FILL[group], edgecolor="#999999", lw=0.8))
    ax.text(col + 0.07, r + 0.24, str(i), fontsize=8, color=MUTED)
    ax.text(col + 0.5, r + 0.64, label, fontsize=9.5, ha="center", va="center",
            color=MUTED if group == "pad" else INK)
for group, x in zip(NAME, (0, 1.05, 1.85, 2.65, 3.45, 4.35, 5.15, 6.8)):
    ax.add_patch(Rectangle((x, 8.25), 0.16, 0.3, facecolor=FILL[group], edgecolor="#999999", lw=0.8))
    ax.text(x + 0.21, 8.4, NAME[group], fontsize=8.5, va="center")
ax.set_xlim(-0.02, 8.3)
ax.set_ylim(8.7, -0.02)
ax.axis("off")
ax.set_title("Everything the panel is told: one 64-byte HID report", loc="left")
finish(fig, "frame.png", "Byte index and meaning, from src/JonsboMonitor/FrameBuilder.cs. Bytes 52-63 are zero.", y=0.1)
