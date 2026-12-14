"""The poster's figures, drawn at the size they are printed at.

The report's figures in adpo.figures are drawn small, for a page of A4, and
an A0 poster would enlarge their 8 pt labels only as far as its columns are
wide. These are drawn at their printed size instead, so a point here is a
point on the paper: labels of 28 to 30 pt and lines of 4.5 pt, which
read from two metres. They take the poster's palette, navy, gold and steel,
name the arms on the plot instead of in a legend, and use the poster's own
typeface, Source Sans 3 from poster/fonts. Like the report's, they read only
results/*.json.
"""

from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from pathlib import Path
from statistics import fmean
from typing import Any

from matplotlib import font_manager
from matplotlib.axes import Axes
from matplotlib.figure import Figure
from matplotlib.ticker import MultipleLocator, PercentFormatter

from adpo import analysis
from adpo.analysis import Arm, Record
from adpo.figures import (
    BENCHMARKS,
    Lines,
    labels,
    load,
    placeholder,
    quality_lines,
    scored,
    spread,
)

NAVY = "#1a2b3c"
GOLD = "#b99b59"
MUTED = "#5a6068"
RULE = "#d8d3c7"
TINT = "#f4efe3"
# The method's colour: DPO and its random subsets, ADPO, ADPO without
# pseudo-labels. ADPO's gold is a shade darker than the poster's rules, so
# that its marks keep 3:1 against the paper.
FAMILY = {0: "#2a6496", 1: "#9a7424", 2: "#8c2f39"}
FONT = "Source Sans 3"
TICK = 28
LABEL = 30
TITLE = 30
LINE = 4.5
MARK = 18
# The published DPO model, a reference that the starting model's maker trained.
PUBLISHED = "AIR-hl/Qwen2.5-1.5B-DPO"
# Width and height in inches, at the size the poster prints them: A0 portrait,
# the page's width of 79.7 cm (31.4 in) or one of its two columns, 39.2 cm.
SIZES = {
    "poster-quality.svg": (31.0, 8.0),
    "poster-panels.svg": (31.0, 4.8),
    "poster-labels.svg": (15.4, 5.9),
    "poster-confidence.svg": (15.4, 5.9),
}
# The storyboard's own figures, which only the poster shows: the answer on
# the page's width beside its part's tab, and two of half that width.
STORY_SIZES = {
    "poster-answer.svg": (29.4, 7.4),
    "poster-gain.svg": (14.1, 4.7),
    "poster-twist.svg": (14.1, 4.7),
}
# Their colours say where a label comes from, as the poster's drawn cards do:
# blue for a person's label, so for DPO, orange for the model's own guess, so
# for ADPO, violet for ADPO's choice of pairs without its guesses.
INK = "#2b2a33"
SOFT = "#5f5e6b"
PERSON = "#1f5f8b"
GUESS = "#bf4a17"
CHOICE = "#6b4e9b"
CORNER = "#e7f1dd"
HOLDS = "#2f6b2a"
# The threshold of the paper's LoRA run, which the poster calls the paper's setting.
PAPER_GAMMA = 1.5


@dataclass(frozen=True)
class Scale:
    """The sizes a set of the figures is drawn at, in points and inches.

    The poster prints them at A0; the report draws the same figures for a page
    of A4, so that both show one picture. ``k`` scales the thin rules and the
    ticks with the type.
    """

    tick: float
    label: float
    line: float
    mark: float
    k: float
    sizes: Mapping[str, tuple[float, float]]


POSTER = Scale(tick=TICK, label=LABEL, line=LINE, mark=MARK, k=1.0, sizes=SIZES)
# The report's text block is 6.5 in wide; its type is 10 pt.
REPORT = Scale(
    tick=8.0,
    label=8.5,
    line=1.6,
    mark=6.0,
    k=0.32,
    sizes={
        "poster-quality.svg": (6.5, 3.1),
        "poster-panels.svg": (6.5, 2.1),
        "poster-labels.svg": (3.2, 2.5),
        "poster-confidence.svg": (3.2, 2.5),
    },
)
# The report's files, by the poster figure each one draws.
REPORT_NAMES = {
    "poster-quality.svg": "report-quality.pdf",
    "poster-panels.svg": "report-panels.pdf",
    "poster-labels.svg": "report-labels.pdf",
    "poster-confidence.svg": "report-confidence.pdf",
}


def draw_poster(
    directory: Path, out: Path, fonts: Path = Path("poster/fonts"), scale: Scale = POSTER
) -> list[Path]:
    """The poster's figures, as SVG files in out, with transparent ground.

    With ``scale=REPORT`` the same figures at the report's size, as PDF files
    named in REPORT_NAMES, without the three that only the poster shows.
    """
    for path in sorted(fonts.glob("SourceSans3-*.otf")):
        font_manager.fontManager.addfont(str(path))

    records = load(directory)
    out.mkdir(parents=True, exist_ok=True)
    drawn = {
        "poster-quality.svg": quality(records, scale),
        "poster-panels.svg": panels(records, scale),
        "poster-labels.svg": label_budget(records, scale),
        "poster-confidence.svg": confidence(records, scale),
    }
    if scale is POSTER:
        drawn |= {
            "poster-answer.svg": answer(records),
            "poster-gain.svg": gain(records),
            "poster-twist.svg": twist(records),
        }
    names = {name: name if scale is POSTER else REPORT_NAMES[name] for name in drawn}
    for name, figure in drawn.items():
        figure.savefig(out / names[name], transparent=True)
    return [out / names[name] for name in drawn]


def new(name: str, scale: Scale) -> Figure:
    sizes = {**STORY_SIZES, **scale.sizes}
    return Figure(figsize=sizes[name], layout="constrained")


def text(**extra: Any) -> dict[str, Any]:
    """Keyword arguments for text in the poster's face and ink."""
    return {"fontfamily": FONT, "color": NAVY} | extra


def style(axes: Axes, scale: Scale) -> None:
    for side in ("top", "right"):
        axes.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        axes.spines[side].set_color(MUTED)
        axes.spines[side].set_linewidth(1.5)
    axes.tick_params(colors=MUTED, labelsize=scale.tick, width=1.5 * scale.k, length=8 * scale.k)
    for tick in axes.get_xticklabels() + axes.get_yticklabels():
        tick.set_fontfamily(FONT)
        tick.set_color(MUTED)
    axes.grid(axis="y", color=RULE, linewidth=1.5 * scale.k)
    axes.set_axisbelow(True)


def reference_levels(
    key: str, dpo: Mapping[int, Record], start: Record | None, records: Sequence[Record]
) -> list[tuple[float, str, str]]:
    """The starting model and the published DPO, as points above our DPO on one benchmark."""
    ours = fmean(run["benchmarks"][key] for run in dpo.values())
    levels: list[tuple[float, str, str]] = []
    if start is not None:
        levels.append((100 * (start["benchmarks"][key] - ours), "starting model", "--"))
    published = next(
        (r for r in records if r.get("model") == PUBLISHED and key in r.get("benchmarks", {})),
        None,
    )
    if published is not None:
        levels.append(
            (100 * (published["benchmarks"][key] - ours), "DPO, full fine-tuning (published)", ":")
        )
    return levels


def plot_lines(axes: Axes, key: str, lines: Lines, size: float, scale: Scale) -> None:
    """Each family's line through its arms, with the interval and the seeds."""
    axes.axhline(0, color=MUTED, linewidth=1.5 * scale.k)
    for family, entries in lines.items():
        ordered = sorted(entries, key=lambda entry: entry[0])
        hue = FAMILY[family]
        axes.plot(
            [x for x, _, _ in ordered],
            [0.0 if d is None else d[key].mean for _, d, _ in ordered],
            color=hue,
            linewidth=scale.line * size,
            zorder=2,
        )
        for x, differences, _ in ordered:
            if differences is None:
                axes.scatter([x], [0.0], s=(scale.mark * size) ** 2, color=hue, zorder=4)
                continue
            difference = differences[key]
            axes.vlines(
                x, difference.low, difference.high, color=hue, linewidth=scale.line * size, zorder=2
            )
            axes.scatter(
                [x] * len(difference.per_seed),
                difference.per_seed,
                s=(0.6 * scale.mark * size) ** 2,
                facecolors="white",
                edgecolors=hue,
                linewidths=2 * scale.k * size,
                zorder=3,
            )
            axes.scatter([x], [difference.mean], s=(scale.mark * size) ** 2, color=hue, zorder=4)


def name(arm: Arm) -> str:
    """The name an arm carries on the plot."""
    if arm.gamma is None:
        return "DPO" if arm.train_size is None else f"DPO, random {arm.train_size / 1000:.0f}k"
    return f"ADPO, γ {arm.gamma:.1f}" if arm.pseudo_labels else "ADPO, no pseudo-labels"


def quality(records: Sequence[Record], scale: Scale = POSTER) -> Figure:
    """The average accuracy over the three benchmarks, in percentage points
    above DPO, against the labels queried.

    Claim 1, as we test it, is the shaded corner where it holds: at most half
    of the labels, and at least DPO's accuracy.
    """
    figure = new("poster-quality.svg", scale)
    axes = figure.add_subplot()
    found = quality_lines(records)
    if found is None:
        return placeholder(figure, axes, "No DPO run in results/ has scores per question yet")
    lines, _, dpo, start = found
    key = analysis.AVERAGE
    full = lines[0][0][0]
    for level, label, dash in reference_levels(key, dpo, start, records):
        axes.axhline(level, color=MUTED, linewidth=2 * scale.k, linestyle=dash, zorder=1)
        axes.text(
            1.06 * full,
            level,
            label,
            ha="right",
            va="bottom",
            **text(fontsize=scale.tick, color=MUTED),
        )
    plot_lines(axes, key, lines, 1.0, scale)
    for family, entries in lines.items():
        for x, differences, arm in entries:
            y = 0.0 if differences is None else differences[key].mean
            if family == 2:
                axes.text(
                    x - 0.9,
                    y + 0.12,
                    name(arm),
                    ha="right",
                    va="bottom",
                    **text(fontsize=scale.tick, color=FAMILY[family], weight="semibold"),
                )
            elif family == 1:
                # Above its point, and left of it where the line rises steeply to the right.
                left = arm.gamma is not None and arm.gamma < 0.75
                axes.text(
                    x - 0.9 if left else x + 1.4,
                    y + 0.1,
                    name(arm),
                    ha="right" if left else "left",
                    va="bottom",
                    **text(fontsize=scale.tick, color=FAMILY[family], weight="semibold"),
                )
            else:
                # Full DPO above its point, its random subsets below theirs.
                above = arm.train_size is None
                axes.text(
                    x + 0.6,
                    y + 0.12 if above else y - 0.12,
                    name(arm),
                    ha="left",
                    va="bottom" if above else "top",
                    **text(fontsize=scale.tick, color=FAMILY[family], weight="semibold"),
                )
    style(axes, scale)
    axes.set_xlim(0, 1.08 * full)
    # The claim's corner, shaded once the data have fixed the axis: left of
    # half the labels and above DPO. Its name sits on the tint, clear of the grid.
    low, high = axes.get_ylim()
    axes.fill_between([0, full / 2], 0, high, color=TINT, zorder=0, linewidth=0)
    axes.set_ylim(low, high)
    axes.text(
        0.012,
        0.975,
        "Claim 1 holds here: DPO's score\nwith at most half of the labels",
        transform=axes.transAxes,
        ha="left",
        va="top",
        zorder=5,
        bbox={"facecolor": TINT, "edgecolor": "none", "pad": 6 * scale.k},
        **text(fontsize=scale.tick, style="italic", color=MUTED),
    )
    axes.set_xlabel("labels queried, in thousands", **text(fontsize=scale.label))
    axes.set_ylabel("accuracy vs. DPO, percentage points", **text(fontsize=scale.label))
    return figure


def panels(records: Sequence[Record], scale: Scale = POSTER) -> Figure:
    """The same, one small panel per benchmark, on a scale of their own."""
    figure = new("poster-panels.svg", scale)
    found = quality_lines(records)
    if found is None:
        return placeholder(
            figure, figure.add_subplot(), "No DPO run in results/ has scores per question yet"
        )
    lines, _, dpo, start = found
    keys = [key for key in BENCHMARKS if key != analysis.AVERAGE]
    grid = figure.subplots(1, len(keys), sharex=True, squeeze=False)
    full = lines[0][0][0]
    for axes, key in zip(grid.flat, keys, strict=True):
        axes.axvspan(0, full / 2, color=TINT, zorder=0, linewidth=0)
        for level, _, dash in reference_levels(key, dpo, start, records):
            axes.axhline(level, color=MUTED, linewidth=1.5 * scale.k, linestyle=dash, zorder=1)
        plot_lines(axes, key, lines, 0.6, scale)
        style(axes, scale)
        axes.set_title(BENCHMARKS[key], loc="left", **text(fontsize=scale.label, weight="semibold"))
        axes.set_xlim(0, 1.08 * full)
    grid.flat[0].set_ylabel("accuracy vs. DPO, points", **text(fontsize=scale.tick))
    figure.supxlabel("labels queried, in thousands", **text(fontsize=scale.tick))
    return figure


def label_budget(records: Sequence[Record], scale: Scale = POSTER) -> Figure:
    """The labels each arm queried over its training steps, on its first seed.

    DPO's random subsets are left out: they query every pair as DPO does, so
    their lines would only retrace DPO's diagonal and stop early on it.
    """
    figure = new("poster-labels.svg", scale)
    axes = figure.add_subplot()
    arms, _ = analysis.group(records)
    ends: list[tuple[float, float, str, str]] = []
    for arm, runs in arms.items():
        if arm.is_subset:
            continue
        record = next(iter(runs.values()))
        points = [
            (entry["step"], entry["queries/total"] / 1000)
            for entry in record.get("history", [])
            if "queries/total" in entry
        ]
        if not points:
            continue
        steps, queries = zip(*points, strict=True)
        hue = FAMILY[arm.family]
        axes.plot(steps, queries, color=hue, linewidth=scale.line)
        ends.append((steps[-1], queries[-1], name(arm), hue))
    if not ends:
        return placeholder(figure, axes, "No run in results/ has queried labels yet")
    style(axes, scale)
    axes.set_ylim(bottom=0)
    last = max(step for step, _, _, _ in ends)
    axes.set_xlim(0, 1.42 * last)
    # The axis ends where training ends; the room right of it holds the names.
    axes.spines["bottom"].set_bounds(0, last)
    axes.set_xticks(list(range(0, int(last) + 1, 200)))
    low, high = axes.get_ylim()
    # The grid stops with the axis, so the names right of it stand on white.
    axes.grid(False)
    for tick in axes.get_yticks():
        if low <= tick <= high:
            axes.plot([0, last], [tick, tick], color=RULE, linewidth=1.5 * scale.k, zorder=0)
    axes.set_ylim(low, high)
    ends.sort(key=lambda end: end[1])
    heights = spread([value for _, value, _, _ in ends], gap=0.085 * (high - low))
    column = 1.06 * last
    for (step, value, label, hue), y in zip(ends, heights, strict=True):
        # A line that ends early leads to its name, in the column right of the longest.
        axes.plot(
            [step, column - 0.02 * last],
            [value, y],
            color=hue,
            linewidth=1.5 * scale.k,
            linestyle=":",
        )
        axes.text(
            column,
            y,
            label,
            ha="left",
            va="center",
            **text(fontsize=scale.tick, color=hue, weight="semibold"),
        )
    axes.set_xlabel("training step", **text(fontsize=scale.label))
    axes.set_ylabel("labels queried, thousands", **text(fontsize=scale.label))
    return figure


def confidence(records: Sequence[Record], scale: Scale = POSTER) -> Figure:
    """Held-out margin against preference accuracy at the end of training, the mean of the seeds."""
    figure = new("poster-confidence.svg", scale)
    axes = figure.add_subplot()
    arms, _ = analysis.group(records)
    points: list[tuple[float, float, Arm]] = []
    for arm, runs in arms.items():
        last = [
            [entry for entry in run.get("history", []) if "eval_rewards/margins" in entry]
            for run in runs.values()
        ]
        if not all(last):
            continue
        ends = [entries[-1] for entries in last]
        points.append(
            (
                fmean(e["eval_rewards/margins"] for e in ends),
                fmean(e["eval_rewards/accuracies"] for e in ends),
                arm,
            )
        )
    if not points:
        return placeholder(figure, axes, "No run in results/ has held-out margins yet")
    adpo = sorted((p for p in points if p[2].family == 1), key=lambda p: p[0])
    if adpo:
        axes.plot(
            [m for m, _, _ in adpo],
            [a for _, a, _ in adpo],
            color=FAMILY[1],
            linewidth=scale.line,
            zorder=2,
        )
    # Names stand on a white backing, so the grid breaks behind them.
    backing = {"facecolor": "white", "edgecolor": "none", "pad": 1.5}
    for margin, accuracy, arm in points:
        hue = FAMILY[arm.family]
        axes.scatter([margin], [accuracy], s=scale.mark**2, color=hue, zorder=3)
        if arm.family == 1:
            axes.text(
                margin + 0.12,
                accuracy + 0.004,
                name(arm),
                ha="left",
                va="bottom",
                bbox=backing,
                zorder=4,
                **text(fontsize=scale.tick, color=hue, weight="semibold"),
            )
    dpo = [p for p in points if p[2].family != 1]
    top = max(a for _, a, _ in points)
    if dpo:
        # One name per colour for the cluster, above it, where ADPO's labels do
        # not reach: DPO and its subsets in blue, the ablation in red beneath.
        left = min(m for m, _, _ in dpo)
        names = [
            ("DPO and its random subsets", FAMILY[0]),
            ("ADPO without pseudo-labels", FAMILY[2]),
        ]
        for row, (label, hue) in enumerate(names):
            axes.annotate(
                label,
                (left, top + 0.008),
                xytext=(0, 1.35 * scale.tick * (len(names) - 1 - row)),
                textcoords="offset points",
                ha="left",
                va="bottom",
                bbox=backing,
                zorder=4,
                **text(fontsize=scale.tick, color=hue, weight="semibold"),
            )
    style(axes, scale)
    axes.grid(axis="x", color=RULE, linewidth=1.5 * scale.k)
    axes.set_xlim(0, 1.15 * max(m for m, _, _ in points))
    axes.set_ylim(top=top + 0.035)
    # Accuracy in per cent, as the poster's text gives it.
    axes.yaxis.set_major_locator(MultipleLocator(0.05))
    axes.yaxis.set_major_formatter(PercentFormatter(xmax=1, decimals=0, symbol="\u2009%"))
    axes.set_xlabel("mean signed reward margin on held-out pairs", **text(fontsize=scale.label))
    axes.set_ylabel("preference accuracy", **text(fontsize=scale.label))
    return figure


def story(axes: Axes, grid: str | None) -> None:
    """The storyboard's axes: two quiet spines, large ticks, a grid on one axis or none."""
    for side in ("top", "right"):
        axes.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        axes.spines[side].set_color(SOFT)
        axes.spines[side].set_linewidth(1.5)
    axes.tick_params(colors=SOFT, labelsize=TICK, width=1.5, length=8)
    for tick in axes.get_xticklabels() + axes.get_yticklabels():
        tick.set_fontfamily(FONT)
        tick.set_color(SOFT)
    axes.grid(visible=False)
    if grid == "x":
        axes.xaxis.grid(visible=True, color=RULE, linewidth=1.5)
    elif grid == "y":
        axes.yaxis.grid(visible=True, color=RULE, linewidth=1.5)
    axes.set_axisbelow(True)


def said(**extra: Any) -> dict[str, Any]:
    """Keyword arguments for text on the storyboard's figures."""
    return {"fontfamily": FONT, "color": INK, "fontsize": TICK} | extra


def answer(records: Sequence[Record], resamples: int = analysis.RESAMPLES) -> Figure:
    """The poster's main result in plain words: the share of the labels each
    way of training asked for, against its score above or below DPO's.

    It shows what decides Claim 1 and nothing else: DPO, ADPO at each
    threshold and DPO on as many random labels as ADPO asked for. Each point
    says what it is, what it scored and whether the claim holds there. The
    arms without pseudo-labels have a figure of their own, gain().
    """
    figure = new("poster-answer.svg", POSTER)
    axes = figure.add_subplot()
    found = quality_lines(records, resamples)
    if found is None:
        return placeholder(figure, axes, "No DPO run in results/ has scores per question yet")
    lines, _, _, _ = found
    key = analysis.AVERAGE
    full = lines[0][0][0]
    adpo = sorted(
        ((100 * x / full, d[key], arm) for x, d, arm in lines.get(1, []) if d is not None),
        key=lambda entry: entry[0],
    )
    # Of DPO's random subsets, those that got as many labels as an ADPO arm asked for.
    random = sorted(
        (
            (100 * x / full, d[key], arm)
            for x, d, arm in lines[0]
            if d is not None and any(abs(100 * x / full - share) < 3 for share, _, _ in adpo)
        ),
        key=lambda entry: entry[0],
    )
    story(axes, "y")
    axes.set_xlim(0, 106)
    lows = [d.low for _, d, _ in adpo + random] + [-0.5]
    highs = [d.high for _, d, _ in adpo + random] + [2.0]
    low, high = min(lows) - 0.3, max(highs) + 1.35
    axes.set_ylim(low, high)
    # The corner where Claim 1 holds: at most half of the labels, at least DPO's score.
    axes.fill_between([0, 50], 0, high, color=CORNER, zorder=0, linewidth=0)
    axes.plot([50, 50], [low, high], color=HOLDS, linewidth=2.5, linestyle=(0, (6, 5)), zorder=1)
    axes.text(
        1.2,
        high - 0.1,
        "Claim 1 holds in this corner:\nat most half of the labels, at least DPO's score",
        ha="left",
        va="top",
        **said(color=HOLDS, weight="semibold"),
    )
    axes.text(51, high - 0.1, "half of the labels", ha="left", va="top", **said(color=HOLDS))
    axes.axhline(0, color=PERSON, linewidth=3, zorder=1)
    # DPO and its random subsets, in the blue of a person's labels.
    axes.plot(
        [x for x, _, _ in random] + [100],
        [d.mean for _, d, _ in random] + [0.0],
        color=PERSON,
        linewidth=2.5,
        linestyle=(0, (2, 3)),
        zorder=2,
    )
    for x, d, _ in random:
        axes.vlines(x, d.low, d.high, color=PERSON, linewidth=LINE, zorder=2)
        axes.scatter(
            [x], [d.mean], s=MARK**2, color="white", edgecolors=PERSON, linewidths=4, zorder=4
        )
        axes.text(
            x - 8,
            d.mean - 0.24,
            f"DPO on a random {x:.0f} %: {d.mean:+.1f}".replace("-", "\u2212"),
            ha="left",
            va="top",
            **said(color=PERSON, weight="semibold"),
        )
    axes.scatter([100], [0.0], s=(1.3 * MARK) ** 2, color=PERSON, zorder=4)
    axes.text(
        100,
        0.22,
        "DPO: a label\nfor every pair",
        ha="center",
        va="bottom",
        **said(color=PERSON, weight="semibold"),
    )
    # ADPO, in the orange of its own guesses.
    axes.plot(
        [x for x, _, _ in adpo],
        [d.mean for _, d, _ in adpo],
        color=GUESS,
        linewidth=2.5,
        linestyle=(0, (2, 3)),
        zorder=2,
    )
    last = max((x for x, _, _ in adpo), default=0.0)
    for x, d, arm in adpo:
        single = len(d.seeds) < 2
        axes.vlines(x, d.low, d.high, color=GUESS, linewidth=LINE, zorder=2)
        axes.scatter(
            [x],
            [d.mean],
            s=(1.3 * MARK) ** 2,
            color="white" if single else GUESS,
            edgecolors=GUESS,
            linewidths=4,
            zorder=4,
        )
        paper = arm.gamma == PAPER_GAMMA
        setting = f"\u03b3 = {arm.gamma}"
        name = f"ADPO at the paper's setting, {setting}" if paper else f"ADPO at {setting}"
        points = f"{d.mean:+.1f} points with {x:.0f} % of the labels".replace("-", "\u2212")
        if single:
            points = f"{x:.0f} % of the labels, {d.mean:+.1f} points".replace("-", "\u2212")
            verdict, hue = "one run only: no clear gain", SOFT
        elif x <= 50 and d.low > 0:
            verdict, hue = "Claim 1 holds" if paper else "Claim 1 holds (exploratory)", HOLDS
        elif x > 50:
            verdict, hue = "Claim 1 fails: more than half", GUESS
        else:
            verdict, hue = "Claim 1 fails: below DPO", GUESS
        right = x == last
        at = x + 1.6 if right else x - 2.2
        side = "left" if right else "right"
        top = d.mean + 0.75
        axes.text(at, top, name, ha=side, va="bottom", **said(color=GUESS, weight="bold"))
        axes.text(at, top - 0.05, points, ha=side, va="top", **said())
        axes.text(at, top - 0.5, verdict, ha=side, va="top", **said(color=hue, weight="bold"))
    # The same labels, head to head: the smallest ADPO arm on every seed against its subset.
    paired = [
        (x, d, next((r for rx, r, _ in random if abs(rx - x) < 3), None))
        for x, d, _ in adpo
        if len(d.seeds) > 1
    ]
    if paired and paired[0][2] is not None:
        x, d, below = paired[0]
        assert below is not None
        at = x + 3.2
        axes.annotate(
            "",
            (at, d.mean),
            (at, below.mean),
            arrowprops={"arrowstyle": "<->", "color": INK, "linewidth": 3, "mutation_scale": 34},
        )
        axes.text(
            at + 1.0,
            (d.mean + below.mean) / 2,
            f"same number of labels:\n{d.mean - below.mean:.1f} points apart",
            ha="left",
            va="center",
            bbox={"facecolor": "white", "edgecolor": "none", "pad": 4},
            zorder=5,
            **said(weight="semibold"),
        )
    axes.xaxis.set_major_locator(MultipleLocator(25))
    axes.xaxis.set_major_formatter(PercentFormatter(decimals=0, symbol="\u2009%"))
    axes.yaxis.set_major_locator(MultipleLocator(0.5))
    axes.yaxis.set_major_formatter(
        lambda value, _: "0" if value == 0 else f"{value:+.1f}".replace("-", "\u2212")
    )
    axes.set_xlabel(
        "labels asked for, as a share of all pairs  (further left = fewer labels)",
        **said(fontsize=LABEL),
    )
    axes.set_ylabel("score compared with DPO, in points", **said(fontsize=LABEL))
    return figure


def gain(records: Sequence[Record], resamples: int = analysis.RESAMPLES) -> Figure:
    """Where ADPO's lead comes from, as two bars on one scale.

    ADPO without pseudo-labels against DPO on as many random labels is what
    choosing the pairs adds; ADPO against ADPO without pseudo-labels is what
    training on its own guesses adds.
    """
    figure = new("poster-gain.svg", POSTER)
    axes = figure.add_subplot()
    arms, _ = analysis.group(records)
    bare = next((arm for arm in arms if arm.family == 2 and scored(arms[arm])), None)
    whole = next(
        (
            arm
            for arm in arms
            if bare is not None
            and arm.family == 1
            and arm.gamma == bare.gamma
            and scored(arms[arm])
        ),
        None,
    )
    if bare is None or whole is None:
        return placeholder(figure, axes, "No run without pseudo-labels in results/ yet")
    asked = fmean(labels(run) for run in arms[bare].values())
    subsets = [arm for arm in arms if arm.is_subset and arm.train_size and scored(arms[arm])]
    subset = min(subsets, key=lambda arm: abs((arm.train_size or 0) - asked), default=None)
    if subset is None or not set(arms[subset]) & set(arms[bare]):
        return placeholder(figure, axes, "No random subset in results/ matches its labels yet")
    key = analysis.AVERAGE
    choice = analysis.compare(arms[bare], arms[subset], resamples=resamples)[key]
    guesses = analysis.compare(arms[whole], arms[bare], resamples=resamples)[key]
    rows = [
        (
            1.2,
            choice,
            CHOICE,
            "choosing which pairs to ask about",
            "ADPO without its guesses  vs.  DPO on as many random labels",
        ),
        (
            0.0,
            guesses,
            GUESS,
            "training on its own guesses",
            "ADPO  vs.  ADPO without its guesses",
        ),
    ]
    story(axes, None)
    for y, d, hue, name, versus in rows:
        axes.barh([y], [d.mean], height=0.4, color=hue, zorder=2)
        axes.plot([d.low, d.high], [y, y], color=INK, linewidth=3, zorder=3)
        axes.text(0.03, y + 0.56, name, ha="left", va="bottom", **said(weight="bold"))
        axes.text(0.03, y + 0.25, versus, ha="left", va="bottom", **said(color=SOFT, fontsize=26))
        axes.text(
            max(d.high, d.mean) + 0.07,
            y,
            f"{d.mean:+.2f}".replace("-", "\u2212"),
            ha="left",
            va="center",
            **said(color=hue, weight="bold", fontsize=LABEL + 10),
        )
    axes.axvline(0, color=SOFT, linewidth=1.5, zorder=1)
    axes.set_ylim(-0.3, 2.12)
    axes.set_xlim(min(-0.1, choice.low - 0.05), max(guesses.high, choice.high) + 0.75)
    axes.set_yticks([])
    axes.spines["left"].set_visible(False)
    axes.xaxis.set_major_locator(MultipleLocator(0.5))
    axes.set_xlabel("points it adds to the average score of three tests", **said(fontsize=LABEL))
    return figure


def twist(records: Sequence[Record]) -> Figure:
    """How sure the model is and how often it is right, on pairs it never saw.

    Two small panels over the same arms, DPO and ADPO from the widest unsure
    zone to the narrowest: the mean margin rises, the agreement with the
    held-out labels falls towards the 50 % of a coin.
    """
    figure = new("poster-twist.svg", POSTER)
    arms, _ = analysis.group(records)
    shown: list[tuple[str, float, float, str]] = []
    full = next((arm for arm in arms if arm.is_dpo), None)
    chosen = ([full] if full is not None else []) + sorted(
        (arm for arm in arms if arm.family == 1), key=lambda arm: -(arm.gamma or 0.0)
    )
    for arm in chosen:
        ends = [
            [entry for entry in run.get("history", []) if "eval_rewards/margins" in entry][-1:]
            for run in arms[arm].values()
        ]
        if not all(ends):
            continue
        shown.append(
            (
                "DPO" if arm.is_dpo else f"\u03b3 {arm.gamma}",
                fmean(end[0]["eval_rewards/margins"] for end in ends),
                100 * fmean(end[0]["eval_rewards/accuracies"] for end in ends),
                PERSON if arm.is_dpo else GUESS,
            )
        )
    if len(shown) < 2:
        return placeholder(
            figure, figure.add_subplot(), "No run in results/ has held-out margins yet"
        )
    sure, right = figure.subplots(1, 2)
    places = list(range(len(shown)))
    names = [name for name, _, _, _ in shown]
    hues = [hue for _, _, _, hue in shown]
    panels = [
        (
            sure,
            [margin for _, margin, _, _ in shown],
            0.0,
            "{:.1f}",
            "how sure it is (mean margin)",
        ),
        (
            right,
            [share for _, _, share, _ in shown],
            50.0,
            "{:.0f} %",
            "how often it agrees with the label",
        ),
    ]
    for axes, values, floor, form, title in panels:
        story(axes, None)
        axes.bar(places, [value - floor for value in values], bottom=floor, width=0.62, color=hues)
        top = floor + 1.22 * (max(values) - floor)
        for place, value, hue in zip(places, values, hues, strict=True):
            axes.text(
                place,
                value + 0.03 * (top - floor),
                form.format(value),
                ha="center",
                va="bottom",
                **said(color=hue, weight="bold"),
            )
        axes.set_ylim(floor, top)
        axes.set_xticks(places, names)
        axes.set_yticks([])
        axes.spines["left"].set_visible(False)
        axes.tick_params(axis="x", length=0, labelsize=TICK)
        axes.set_title(title, loc="left", pad=14, **said(weight="semibold"))
    right.set_xlabel("50 % would be a coin flip", **said(color=SOFT))
    sure.set_xlabel("ADPO asks for fewer labels \u2192", **said(color=SOFT))
    return figure
