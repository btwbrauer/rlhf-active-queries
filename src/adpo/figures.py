"""The figures for poster and report, drawn from the results files alone.

Every figure reads only results/*.json, so that it can be redrawn from the
repository and traced back to the runs it shows. The colours are the reference
palette of the dataviz guidelines in its fixed order, light mode, since both
documents end up on paper. The colour says the method: DPO with its random
subsets, ADPO, ADPO without pseudo-labels. The marker says the arm, in the
order of adpo.analysis.Arm.slot, so that an arm keeps both from figure to
figure. Three of the hues sit below 3:1 contrast on the paper, so every arm
also carries a marker of its own and a label in ink. The models we only
benchmarked are grey.
"""

import json
from collections.abc import Mapping, Sequence
from pathlib import Path
from statistics import fmean
from typing import Any, Literal

from matplotlib.axes import Axes
from matplotlib.figure import Figure
from matplotlib.lines import Line2D

from adpo import analysis
from adpo.analysis import Arm, Difference, Record

SURFACE = "#fcfcfb"
INK = "#0b0b0b"
MUTED = "#52514e"
RULE = "#d9d8d3"
SERIES = ("#2a78d6", "#eb6834", "#1baf7a", "#eda100", "#e87ba4", "#008300", "#4a3aa7", "#e34948")
MARKERS = ("o", "s", "D", "^", "v", "P", "X", "*")
# The markers of the models we only benchmarked, which have no arm.
OTHER_MARKERS = ("x", "+", "1", "2")
BENCHMARKS = {
    "arc_challenge/acc_norm": "ARC-Challenge",
    "hellaswag/acc_norm": "HellaSwag",
    "truthfulqa_mc2/acc": "TruthfulQA (mc2)",
    analysis.AVERAGE: "Average",
}


def load(directory: Path, runs: Sequence[str] | None = None) -> list[dict[str, Any]]:
    """The newest results file of every run, or of the runs named.

    Runs we trained come first, by arm and seed, the models we only
    benchmarked after them.
    """
    newest: dict[str, dict[str, Any]] = {}
    for path in sorted(directory.glob("*.json")):
        record: dict[str, Any] = json.loads(path.read_text())
        name = record.setdefault("run", path.stem)
        if runs is not None and name not in runs:
            continue
        if name not in newest or record.get("started", "") > newest[name].get("started", ""):
            newest[name] = record

    def slot(record: dict[str, Any]) -> tuple[bool, tuple[int, bool, int, float, str], int, str]:
        arm = Arm.of(record)
        if arm is None:
            return (True, (0, False, 0, 0.0, ""), 0, record["run"])
        return (False, arm.slot(), int(record["settings"].get("seed", 0)), record["run"])

    return sorted(newest.values(), key=slot)


def draw_all(directory: Path, out: Path, runs: Sequence[str] | None = None) -> list[Path]:
    """Every figure in out, as SVG for the poster and as PDF for the report's LaTeX.

    Returns the SVG files; each has its PDF beside it.
    """
    records = load(directory, runs)
    out.mkdir(parents=True, exist_ok=True)
    figures = {
        "label-budget.svg": label_budget(records),
        "benchmarks.svg": benchmarks(records),
        "quality-labels.svg": quality_labels(records),
    }
    for name, figure in figures.items():
        figure.savefig(out / name, facecolor=SURFACE)
        figure.savefig((out / name).with_suffix(".pdf"), facecolor=SURFACE)
    return [out / name for name in figures]


def label_budget(records: Sequence[Record]) -> Figure:
    """The labels each arm has queried over its training steps, on its first seed."""
    figure = Figure(figsize=(4.8, 3.0), layout="constrained")
    axes = figure.add_subplot()
    arms, _ = analysis.group(records)
    marks = markers(arms)
    ends: list[tuple[float, float, str]] = []
    for arm, runs in arms.items():
        record = next(iter(runs.values()))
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
            color=colour(arm),
            linewidth=1.8,
            marker=marks[arm],
            markersize=5,
            markevery=max(1, len(steps) // 6),
        )
        ends.append((steps[-1], queries[-1], arm.short))
    if not ends:
        return placeholder(figure, axes, "No run in results/ has queried labels yet")
    style(axes, grid="y")
    axes.set_xlabel("training step")
    axes.set_ylabel("labels queried")
    axes.set_ylim(bottom=0)
    label_ends(axes, ends)
    return figure


def benchmarks(records: Sequence[Record]) -> Figure:
    """Each arm's benchmark scores, the mean over its seeds, with one standard error."""
    figure = Figure(figsize=(6.4, 3.0), layout="constrained")
    axes = figure.add_subplot()
    arms, others = analysis.group(records)
    marks = markers(arms)
    series: list[tuple[str, str, str, list[Mapping[str, float]]]] = []
    for arm, runs in arms.items():
        scores = [record["benchmarks"] for record in runs.values() if record.get("benchmarks")]
        if scores:
            series.append((arm.short, colour(arm), marks[arm], scores))
    for i, record in enumerate(other for other in others if other.get("benchmarks")):
        series.append(
            (record["run"], MUTED, OTHER_MARKERS[i % len(OTHER_MARKERS)], [record["benchmarks"]])
        )
    if not series:
        return placeholder(figure, axes, "No run in results/ has benchmark scores yet")
    rows = list(BENCHMARKS)
    band = 0.5 / len(series)
    for position, (label, hue, marker, scores) in enumerate(series):
        offset = (position - (len(series) - 1) / 2) * band
        found = [key for key in rows if all(key in score for score in scores)]
        axes.errorbar(
            [100 * fmean(score[key] for score in scores) for key in found],
            [rows.index(key) + offset for key in found],
            xerr=[100 * fmean(score.get(f"{key}_stderr", 0) for score in scores) for key in found],
            fmt=marker,
            color=hue,
            markersize=6,
            elinewidth=1.2,
            capsize=0,
            label=label,
        )
    style(axes, grid="x")
    axes.set_yticks(range(len(rows)), [BENCHMARKS[key] for key in rows])
    axes.invert_yaxis()
    axes.set_xlabel("score in %, with one standard error")
    figure.legend(frameon=False, labelcolor=INK, loc="outside right upper", fontsize=8)
    return figure


def quality_labels(records: Sequence[Record], resamples: int = analysis.RESAMPLES) -> Figure:
    """How far each arm scores above DPO against the labels it queried, a panel per benchmark.

    An arm is a point at the mean of its seeds' labels, with the 95 % interval
    of the paired bootstrap in adpo.analysis.compare and a hollow mark per
    seed. DPO sits at 0, at the end of the line through its random subsets.
    The dashed line is the model the runs started from. An arm that differs
    from the DPO runs in any other setting has no DPO to be measured against
    and is left out.
    """
    figure = Figure(figsize=(6.4, 4.8), layout="constrained")
    found = quality_lines(records, resamples)
    if found is None:
        return placeholder(
            figure, figure.add_subplot(), "No DPO run in results/ has scores per question yet"
        )
    lines, marks, dpo, start = found
    grid = figure.subplots(2, 2, sharex=True, squeeze=False)
    for axes, key in zip(grid.flat, BENCHMARKS, strict=True):
        draw_quality(axes, key, lines, marks, dpo, start)
        axes.set_title(BENCHMARKS[key], loc="left", fontsize=9, color=INK)
    # The panels share the axis of labels, room to the right of DPO included.
    most = max(x for entries in lines.values() for x, _, _ in entries)
    grid.flat[0].set_xlim(0, 1.05 * most)
    handles: list[Line2D] = [
        Line2D([], [], color=colour(arm), marker=marks[arm], linestyle="none", label=arm.short)
        for entries in lines.values()
        for _, _, arm in entries
    ]
    if start is not None:
        handles.append(Line2D([], [], color=MUTED, linestyle="--", label="starting model"))
    figure.supxlabel("labels queried, in thousands", color=INK, fontsize=9)
    figure.supylabel("points above DPO, with the 95 % interval", color=INK, fontsize=9)
    figure.legend(
        handles=handles,
        frameon=False,
        labelcolor=INK,
        loc="outside upper center",
        ncols=3,
        fontsize=8,
    )
    return figure


Lines = dict[int, list[tuple[float, dict[str, Difference] | None, Arm]]]


def quality_lines(
    records: Sequence[Record], resamples: int = analysis.RESAMPLES
) -> tuple[Lines, dict[Arm, str], Mapping[int, Record], Record | None] | None:
    """What quality_labels draws: per family the arms, their markers, DPO and the start.

    Per family the arms are (labels in thousands, difference to DPO or None for
    DPO, arm). None when no DPO run has scores per question.
    """
    arms, others = analysis.group(records)
    marks = markers(arms)
    reference = next((arm for arm, runs in arms.items() if arm.is_dpo and scored(runs)), None)
    if reference is None:
        return None
    dpo = arms[reference]
    lines: Lines = {0: [(fmean(labels(run) for run in dpo.values()) / 1000, None, reference)]}
    for arm, runs in arms.items():
        if arm == reference or arm.rest != reference.rest or not scored(runs):
            continue
        if not set(runs) & set(dpo):
            continue
        differences = analysis.compare(runs, dpo, resamples=resamples)
        seeds = differences[analysis.AVERAGE].seeds
        lines.setdefault(arm.family, []).append(
            (fmean(labels(runs[s]) for s in seeds) / 1000, differences, arm)
        )
    start = next(
        (
            other
            for other in others
            if other.get("model") == reference.setting("model_name_or_path")
            and other.get("benchmarks")
        ),
        None,
    )
    return lines, marks, dpo, start


def draw_quality(
    axes: Axes,
    key: str,
    lines: Lines,
    marks: Mapping[Arm, str],
    dpo: Mapping[int, Record],
    start: Record | None,
) -> None:
    """One benchmark's panel of quality_labels."""
    axes.axhline(0, color=RULE, linewidth=1)
    if start is not None:
        level = start["benchmarks"][key] - fmean(run["benchmarks"][key] for run in dpo.values())
        axes.axhline(100 * level, color=MUTED, linewidth=1, linestyle="--")
    for family, entries in lines.items():
        ordered = sorted(entries, key=lambda entry: entry[0])
        hue = SERIES[family]
        axes.plot(
            [x for x, _, _ in ordered],
            [0.0 if d is None else d[key].mean for _, d, _ in ordered],
            color=hue,
            linewidth=1.4,
            zorder=2,
        )
        for x, differences, arm in ordered:
            if differences is None:
                axes.scatter([x], [0.0], marker=marks[arm], s=30, color=hue, zorder=3)
                continue
            difference = differences[key]
            axes.vlines(x, difference.low, difference.high, color=hue, linewidth=1.2, zorder=2)
            axes.scatter(
                [x] * len(difference.per_seed),
                difference.per_seed,
                marker=marks[arm],
                s=16,
                facecolors="none",
                edgecolors=hue,
                linewidths=0.8,
                zorder=3,
            )
            axes.scatter([x], [difference.mean], marker=marks[arm], s=30, color=hue, zorder=4)
    style(axes, grid="y")


def markers(arms: Mapping[Arm, object]) -> dict[Arm, str]:
    """A marker per arm in slot order, so that an arm keeps it from figure to figure."""
    if len(arms) > len(MARKERS):
        raise ValueError(
            f"{len(arms)} arms but {len(MARKERS)} markers: name the runs to draw, "
            "or split them over several figures"
        )
    return {arm: MARKERS[i] for i, arm in enumerate(arms)}


def colour(arm: Arm) -> str:
    """The colour of the arm's method."""
    return SERIES[arm.family]


def scored(runs: Mapping[int, Record]) -> bool:
    """Whether every run of an arm has scores per question and a count of its labels."""
    return all("per_question" in run and analysis.labels(run) is not None for run in runs.values())


def labels(run: Record) -> float:
    """The labels a run queried, for a run that scored() vouches has them."""
    count = analysis.labels(run)
    if count is None:
        raise ValueError(f"{run.get('run')} has no count of its labels")
    return count


def label_ends(axes: Axes, ends: list[tuple[float, float, str]]) -> None:
    """Name each line right of its end, spread apart where the ends lie close together."""
    last = max(step for step, _, _ in ends)
    axes.set_xlim(right=1.25 * last)
    low, high = axes.get_ylim()
    ends = sorted(ends, key=lambda end: end[1])
    heights = spread([value for _, value, _ in ends], gap=0.07 * (high - low))
    for (step, _, name), y in zip(ends, heights, strict=True):
        axes.text(
            step + 0.03 * last,
            y,
            name,
            ha="left",
            va="center",
            color=INK,
            fontsize=8,
            bbox={"facecolor": SURFACE, "edgecolor": "none", "pad": 0.6},
        )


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
