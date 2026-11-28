"""Print every number the report and the poster quote, from results/ alone.

    uv run python scripts/report_numbers.py

The arms with their mean scores, labels and held-out statistics; every paired
comparison the text cites, with its 95 % interval; and the compute the records
time. A sentence in the report that gives a number should find it here, so a
reader can check it against the runs without rerunning any of them.
"""

import argparse
from collections.abc import Mapping
from datetime import datetime
from pathlib import Path
from statistics import fmean

from adpo import analysis
from adpo.analysis import Arm, Record
from adpo.figures import load

NAMES = {
    "arc_challenge/acc_norm": "ARC",
    "hellaswag/acc_norm": "HellaSwag",
    "truthfulqa_mc2/acc": "TruthfulQA",
    analysis.AVERAGE: "Average",
}
# The comparisons the report makes, as (A, B): A's points above B's.
COMPARISONS = (
    ("ADPO γ 1.5", "DPO"),
    ("ADPO γ 1.0", "DPO"),
    ("ADPO γ 0.5", "DPO"),
    ("Random γ 1.5 budget", "DPO"),
    ("Random γ 1.0 budget", "DPO"),
    ("Random no-PL budget", "DPO"),
    ("ADPO γ 1.5", "Random γ 1.5 budget"),
    ("ADPO γ 1.0", "Random γ 1.0 budget"),
    ("ADPO γ 1.5 no PL", "Random no-PL budget"),
    ("ADPO γ 1.5 no PL", "DPO"),
    ("ADPO γ 1.5", "ADPO γ 1.5 no PL"),
    ("ADPO γ 1.0", "ADPO γ 1.5"),
    ("ADPO γ 0.5", "ADPO γ 1.5"),
)


def name(arm: Arm, arms: Mapping[Arm, Mapping[int, Record]]) -> str:
    """The arm's name in the report's tables."""
    if arm.is_dpo:
        return "DPO"
    if arm.gamma is not None:
        return f"ADPO γ {float(arm.gamma)}" + ("" if arm.pseudo_labels else " no PL")
    size = arm.train_size or 0
    nearest = min(
        (other for other in arms if other.gamma is not None),
        key=lambda other: abs(mean_labels(arms[other]) - size),
    )
    budget = "no-PL" if not nearest.pseudo_labels else f"γ {float(nearest.gamma or 0)}"
    return f"Random {budget} budget"


def mean_labels(runs: Mapping[int, Record]) -> float:
    counts = [count for run in runs.values() if (count := analysis.labels(run)) is not None]
    return fmean(counts) if counts else 0.0


def last_eval(run: Record, key: str) -> float | None:
    values = [entry[key] for entry in run.get("history", []) if key in entry]
    return float(values[-1]) if values else None


def mean_of(runs: Mapping[int, Record], key: str) -> float | None:
    values = [value for run in runs.values() if (value := last_eval(run, key)) is not None]
    return fmean(values) if values else None


def hours(run: Record) -> float | None:
    started, finished = run.get("started"), run.get("finished")
    if not started or not finished:
        return None
    return (
        datetime.fromisoformat(finished) - datetime.fromisoformat(started)
    ).total_seconds() / 3600


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--results", type=Path, default=Path("results"))
    args = parser.parse_args()
    arms, others = analysis.group(load(args.results))
    named = {name(arm, arms): runs for arm, runs in arms.items()}

    print("Arms, means over seeds, scores in %")
    header = ("arm", "seeds", "labels", *NAMES.values(), "pref.acc", "margin", "inside γ")
    print("\t".join(header))
    for arm_name, runs in named.items():
        scores = [100 * fmean(run["benchmarks"][key] for run in runs.values()) for key in NAMES]
        labels = mean_labels(runs)
        accuracy = mean_of(runs, "eval_rewards/accuracies")
        margin = mean_of(runs, "eval_rewards/margins")
        inside = mean_of(runs, "eval_queries/fraction")
        row = (
            arm_name,
            str(len(runs)),
            f"{labels:,.0f}" if labels else "all",
            *(f"{score:.2f}" for score in scores),
            f"{accuracy:.3f}" if accuracy is not None else "",
            f"{margin:.2f}" if margin is not None else "",
            f"{inside:.2f}" if inside is not None else "",
        )
        print("\t".join(row))
        for seed, run in runs.items():
            count = analysis.labels(run)
            print(
                f"\t  seed {seed}: {run['run']}, labels {count:,.0f}"
                if count is not None
                else f"\t  seed {seed}: {run['run']}"
            )

    print("\nModels only benchmarked, scores in %")
    for record in others:
        scores = (f"{100 * record['benchmarks'][key]:.2f}" for key in NAMES)
        print("\t".join((record["run"], *scores)))

    print("\nPaired differences, points, mean [95 % interval] (per seed)")
    for a, b in COMPARISONS:
        if a not in named or b not in named:
            continue
        differences = analysis.compare(named[a], named[b])
        print(f"{a} − {b}, seeds {differences[analysis.AVERAGE].seeds}")
        for key, label in NAMES.items():
            d = differences[key]
            per_seed = ", ".join(f"{value:+.2f}" for value in d.per_seed)
            verdict = "above" if d.low > 0 else "below" if d.high < 0 else "inside"
            print(f"\t{label}\t{d.mean:+.2f} [{d.low:+.3f}, {d.high:+.3f}] {verdict}\t({per_seed})")

    print("\nCompute the records time, training process only, hours")
    total = 0.0
    for runs in named.values():
        for run in runs.values():
            spent = hours(run)
            if spent is not None:
                total += spent
                print(f"\t{run['run']}\t{spent:.2f}")
    count = sum(len(runs) for runs in named.values())
    print(f"\t{count} runs\t{total:.1f}")


if __name__ == "__main__":
    main()
