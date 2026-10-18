"""The figures for poster and report, drawn from the results files alone.

Every figure reads only results/*.json, so that it can be redrawn from the
repository and traced back to the runs it shows. The colours are the reference
palette of the dataviz guidelines in its fixed order, light mode, since both
documents end up on paper. Runs take the slots in a stable order, DPO first and
ADPO after it by γ, so that a run keeps its colour from figure to figure. Three
of the hues sit below 3:1 contrast on the paper, so every series also carries a
marker of its own and a label in ink.
"""

import json
from collections.abc import Sequence
from pathlib import Path
from typing import Any, Literal

from matplotlib.axes import Axes
from matplotlib.figure import Figure

SURFACE = "#fcfcfb"
INK = "#0b0b0b"
MUTED = "#52514e"
RULE = "#d9d8d3"
SERIES = ("#2a78d6", "#eb6834", "#1baf7a", "#eda100", "#e87ba4", "#008300", "#4a3aa7", "#e34948")
MARKERS = ("o", "s", "D", "^", "v", "P", "X", "*")
BENCHMARKS = {
    "arc_challenge/acc_norm": "ARC-Challenge",
    "hellaswag/acc_norm": "HellaSwag",
    "truthfulqa_mc2/acc": "TruthfulQA (mc2)",
    "benchmarks/average": "Average",
}


def load(directory: Path, runs: Sequence[str] | None = None) -> list[dict[str, Any]]:
    """The newest results file of every run, or of the runs named, in slot order."""
    newest: dict[str, dict[str, Any]] = {}
    for path in sorted(directory.glob("*.json")):
        record: dict[str, Any] = json.loads(path.read_text())
        name = record.setdefault("run", path.stem)
        if runs is not None and name not in runs:
            continue
        if name not in newest or record.get("started", "") > newest[name].get("started", ""):
            newest[name] = record
    if len(newest) > len(SERIES):
        raise ValueError(
            f"{len(newest)} runs but {len(SERIES)} colours: name the runs to draw, "
            "or split them over several figures"
        )

    def slot(record: dict[str, Any]) -> tuple[bool, float, str]:
        gamma = record.get("settings", {}).get("gamma")
        return (gamma is not None, float(gamma or 0), record["run"])

    return sorted(newest.values(), key=slot)


def draw_all(directory: Path, out: Path, runs: Sequence[str] | None = None) -> list[Path]:
    """Every figure, as SVG files in out, for the documents to include."""
    records = load(directory, runs)
    out.mkdir(parents=True, exist_ok=True)
    paths = [out / "label-budget.svg", out / "benchmarks.svg"]
    label_budget(records).savefig(paths[0], facecolor=SURFACE)
    benchmarks(records).savefig(paths[1], facecolor=SURFACE)
    return paths


def label_budget(records: Sequence[dict[str, Any]]) -> Figure:
    """The labels each run has queried, over its training steps."""
    figure = Figure(figsize=(4.8, 3.0), layout="constrained")
    axes = figure.add_subplot()
    ends: list[tuple[float, float, str]] = []
    for i, record in enumerate(records):
        points = [
            (entry["step"], entry["queries/total"])
            for entry in record.get("history", [])
            if "queries/total" in entry
        ]
        if not points:
            continue
        steps, queries = zip(*points, strict=True)
        axes.plot(
            steps,
            queries,
            color=SERIES[i],
            linewidth=1.8,
            marker=MARKERS[i],
            markersize=5,
            markevery=max(1, len(steps) // 6),
            label=record["run"],
        )
        ends.append((steps[-1], queries[-1], record["run"]))
    if not ends:
        return placeholder(figure, axes, "No run in results/ has queried labels yet")
    style(axes, grid="y")
    axes.set_xlabel("training step")
    axes.set_ylabel("labels queried")
    axes.set_ylim(bottom=0)
    label_ends(axes, ends)
    axes.legend(frameon=False, labelcolor=INK, loc="upper left")
    return figure


def benchmarks(records: Sequence[dict[str, Any]]) -> Figure:
    """Each run's benchmark scores with their standard errors, one row per benchmark."""
    figure = Figure(figsize=(4.8, 3.0), layout="constrained")
    axes = figure.add_subplot()
    scored = [(i, record) for i, record in enumerate(records) if record.get("benchmarks")]
    if not scored:
        return placeholder(figure, axes, "No run in results/ has benchmark scores yet")
    rows = list(BENCHMARKS)
    band = 0.5 / max(1, len(scored))
    for position, (i, record) in enumerate(scored):
        offset = (position - (len(scored) - 1) / 2) * band
        found = [key for key in rows if key in record["benchmarks"]]
        axes.errorbar(
            [100 * record["benchmarks"][key] for key in found],
            [rows.index(key) + offset for key in found],
            xerr=[100 * record["benchmarks"].get(f"{key}_stderr", 0) for key in found],
            fmt=MARKERS[i],
            color=SERIES[i],
            markersize=6,
            elinewidth=1.2,
            capsize=0,
            label=record["run"],
        )
    style(axes, grid="x")
    axes.set_yticks(range(len(rows)), [BENCHMARKS[key] for key in rows])
    axes.invert_yaxis()
    axes.set_xlabel("score in %, with one standard error")
    axes.legend(frameon=False, labelcolor=INK, loc="lower right")
    return figure


def label_ends(axes: Axes, ends: list[tuple[float, float, str]]) -> None:
    """Name each line right of its end, spread apart where the ends lie close together."""
    last = max(step for step, _, _ in ends)
    axes.set_xlim(right=1.25 * last)
    low, high = axes.get_ylim()
    ends = sorted(ends, key=lambda end: end[1])
    heights = spread([value for _, value, _ in ends], gap=0.07 * (high - low))
    for (step, _, name), y in zip(ends, heights, strict=True):
        axes.text(step + 0.03 * last, y, name, ha="left", va="center", color=INK, fontsize=8)


def spread(values: list[float], gap: float) -> list[float]:
    """Heights at least gap apart and as close to the sorted values as they can be.

    Labels that would overlap form a cluster, centred on the mean of their
    values, and neighbouring clusters merge until none overlap.
    """
    clusters: list[list[float]] = []
    for value in values:
        clusters.append([value])
        while len(clusters) > 1:
            lower, upper = clusters[-2], clusters[-1]
            top = sum(lower) / len(lower) + gap * (len(lower) - 1) / 2
            bottom = sum(upper) / len(upper) - gap * (len(upper) - 1) / 2
            if bottom - top >= gap:
                break
            clusters[-2:] = [lower + upper]
    heights: list[float] = []
    for cluster in clusters:
        start = sum(cluster) / len(cluster) - gap * (len(cluster) - 1) / 2
        heights += [start + k * gap for k in range(len(cluster))]
    return heights


def style(axes: Axes, grid: Literal["x", "y"]) -> None:
    for side in ("top", "right"):
        axes.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        axes.spines[side].set_color(RULE)
    axes.tick_params(colors=MUTED, labelcolor=MUTED)
    axes.xaxis.label.set_color(INK)
    axes.yaxis.label.set_color(INK)
    axes.grid(axis=grid, color=RULE, linewidth=0.6)
    axes.set_axisbelow(True)


def placeholder(figure: Figure, axes: Axes, message: str) -> Figure:
    """A figure that says what is missing, so the documents still build."""
    axes.set_axis_off()
    axes.text(0.5, 0.5, message, ha="center", va="center", color=MUTED, transform=axes.transAxes)
    return figure
