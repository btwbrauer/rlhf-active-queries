"""The study's arms and the paired comparisons between them, from the results files.

A run we trained belongs to an arm: the settings it shares with the other runs
of its configuration, all of them but the seed and where it wrote. The arms are
DPO, DPO on a random subset, and ADPO at one γ, with or without pseudo-labels.
A random subset holds as many pairs as an arm queried on its seed, so its size
differs from seed to seed, and the arm it matches is what holds its runs together.
Two arms compare on the seeds both ran, question by question, since every run
answers the same questions in the same order (adpo.evaluation.per_question).
"""

import json
from collections.abc import Iterable, Mapping
from dataclasses import dataclass
from statistics import fmean
from typing import Any

import numpy as np
from numpy.typing import NDArray

# The benchmarks of the paper's appendix B, and the mean of their scores.
BENCHMARKS = ("arc_challenge/acc_norm", "hellaswag/acc_norm", "truthfulqa_mc2/acc")
AVERAGE = "benchmarks/average"
# Draws of the paired bootstrap. A verdict can hang on a bound next to zero: at
# 10,000 draws the second claim's on HellaSwag moved between 0 and +0.007 points
# with the bootstrap's own seed, at 100,000 and at a million it holds at +0.003.
RESAMPLES = 100_000
# Settings that tell the runs of one arm apart, or only say where a run wrote.
_PER_RUN = frozenset({"seed", "output_dir", "run_name", "resume_from_checkpoint"})
# A results file leaves out every setting at its default, the seed too.
_DEFAULT_SEED = 42
# How far a random subset's size may lie from the labels of the arm it matches.
# It is larger by the pairs TRL then drops, 1.7 % of UltraFeedback.
_SAME_BUDGET = 0.05

type Record = Mapping[str, Any]


@dataclass(frozen=True)
class Arm:
    """What the runs of one configuration share: every setting but the seed."""

    gamma: float | None = None
    pseudo_labels: bool = True
    # The pairs of a random subset, the mean of the runs' sizes where they differ by seed.
    train_size: int | None = None
    # Every other setting, as sorted JSON, so that runs which differ in any
    # setting but the seed never share an arm.
    rest: str = "{}"

    @classmethod
    def of(cls, record: Record) -> "Arm | None":
        """The arm of a run we trained; None for a model we only benchmarked."""
        if record.get("settings") is None:
            return None
        settings = {k: v for k, v in record["settings"].items() if k not in _PER_RUN}
        return cls(
            gamma=settings.pop("gamma", None),
            pseudo_labels=settings.pop("pseudo_labels", True),
            train_size=settings.pop("train_size", None),
            rest=json.dumps(settings, sort_keys=True),
        )

    @property
    def is_dpo(self) -> bool:
        """DPO on every pair, the arm the others are measured against."""
        return self.gamma is None and self.train_size is None

    @property
    def is_subset(self) -> bool:
        """DPO on a random subset of the pairs."""
        return self.gamma is None and self.train_size is not None

    @property
    def family(self) -> int:
        """0 for DPO and its random subsets, 1 for ADPO, 2 for ADPO without pseudo-labels."""
        return 0 if self.gamma is None else 1 if self.pseudo_labels else 2

    @property
    def label(self) -> str:
        if self.gamma is None:
            return "DPO" if self.train_size is None else f"DPO on {self.train_size:,} random pairs"
        name = "ADPO" if self.pseudo_labels else "ADPO without pseudo-labels"
        return f"{name}, γ {float(self.gamma)}"

    @property
    def short(self) -> str:
        """The label for a figure, where the long one does not fit."""
        if self.gamma is None:
            if self.train_size is None:
                return "DPO"
            thousands = self.train_size / 1000
            size = f"{thousands:.0f}k" if thousands >= 1 else f"{self.train_size}"
            return f"DPO, {size} random"
        name = "ADPO" if self.pseudo_labels else "ADPO, no pseudo-labels"
        return f"{name}, γ {float(self.gamma)}"

    def setting(self, key: str) -> Any:
        """One of the other settings the runs share, None where they leave it at its default."""
        return json.loads(self.rest).get(key)

    def slot(self) -> tuple[int, bool, int, float, str]:
        """DPO first, then its random subsets by size, then ADPO and its ablation by γ."""
        size = self.train_size
        return (self.family, size is not None, size or 0, self.gamma or 0.0, self.rest)


@dataclass(frozen=True)
class Difference:
    """How many points arm A scores above arm B, over the seeds both ran.

    ``low`` and ``high`` bound the 95 % interval of a paired bootstrap that
    resamples the seeds and, shared by every seed, the questions.
    """

    seeds: tuple[int, ...]
    mean: float
    low: float
    high: float
    per_seed: tuple[float, ...]


def group(records: Iterable[Record]) -> tuple[dict[Arm, dict[int, Record]], list[Record]]:
    """The runs we trained by arm and seed, the newest of each, and the models only benchmarked."""
    arms: dict[Arm, dict[int, Record]] = {}
    others: list[Record] = []
    for record in records:
        arm = Arm.of(record)
        if arm is None:
            others.append(record)
            continue
        _keep_newest(arms.setdefault(arm, {}), record)
    arms = _join_subsets(arms)
    ordered = {arm: dict(sorted(arms[arm].items())) for arm in sorted(arms, key=Arm.slot)}
    return ordered, others


def _keep_newest(runs: dict[int, Record], record: Record) -> None:
    """Add a run to an arm's runs by seed, unless a newer one holds its seed."""
    seed = int(record["settings"].get("seed", _DEFAULT_SEED))
    if seed not in runs or record.get("started", "") > runs[seed].get("started", ""):
        runs[seed] = record


def _join_subsets(arms: Mapping[Arm, dict[int, Record]]) -> dict[Arm, dict[int, Record]]:
    """The arms, with the random subsets that match one arm's labels joined into one arm.

    A subset that matches no arm keeps an arm of its own, by its size.
    """
    joined = {arm: runs for arm, runs in arms.items() if not arm.is_subset}
    by_budget: dict[Arm, dict[int, Record]] = {}
    for arm, runs in arms.items():
        if arm.train_size is None or not arm.is_subset:
            continue
        for seed, record in runs.items():
            budget = _budget(arm.train_size, arm.rest, seed, arms)
            if budget is None:
                joined.setdefault(arm, {})[seed] = record
            else:
                _keep_newest(by_budget.setdefault(budget, {}), record)
    for budget, runs in by_budget.items():
        size = round(fmean(run["settings"]["train_size"] for run in runs.values()))
        joined.setdefault(Arm(train_size=size, rest=budget.rest), {}).update(runs)
    return joined


def _budget(
    size: int, rest: str, seed: int, arms: Mapping[Arm, Mapping[int, Record]]
) -> Arm | None:
    """The arm with the settings rest that queried about size labels on seed, if one did."""
    queried = {
        arm: count
        for arm, runs in arms.items()
        if arm.gamma is not None
        and arm.rest == rest
        and seed in runs
        and (count := labels(runs[seed])) is not None
    }
    nearest = min(queried, key=lambda arm: abs(queried[arm] - size), default=None)
    if nearest is None or abs(queried[nearest] - size) > _SAME_BUDGET * size:
        return None
    return nearest


def labels(record: Record) -> float | None:
    """The labels a run queried in training, as its last log counts them."""
    totals = [
        entry["queries/total"] for entry in record.get("history", []) if "queries/total" in entry
    ]
    return float(totals[-1]) if totals else None


def compare(
    a: Mapping[int, Record],
    b: Mapping[int, Record],
    *,
    resamples: int = RESAMPLES,
    seed: int = 0,
) -> dict[str, Difference]:
    """A's scores minus B's on every benchmark and on their mean, paired by seed and question.

    Both arms answered the same questions, and their runs on one seed started
    from the same adapter and saw the pairs in the same order, so pairing
    cancels what they share. The bootstrap draws the seeds once for all
    benchmarks and the questions for each, so that the mean over the
    benchmarks is resampled the way it is computed.
    """
    seeds = sorted(set(a) & set(b))
    if not seeds:
        raise ValueError("the arms share no seed")
    for record in (*(a[s] for s in seeds), *(b[s] for s in seeds)):
        if "per_question" not in record:
            raise ValueError(f"{record.get('run')} has no scores per question")
    rng = np.random.default_rng(seed)
    seed_counts = rng.multinomial(len(seeds), np.full(len(seeds), 1 / len(seeds)), size=resamples)
    per_seed: dict[str, NDArray[np.float64]] = {}
    samples: dict[str, NDArray[np.float64]] = {}
    for benchmark in BENCHMARKS:
        rows: list[NDArray[np.float64]] = []
        for s in seeds:
            x = np.asarray(a[s]["per_question"][benchmark], dtype=np.float64)
            y = np.asarray(b[s]["per_question"][benchmark], dtype=np.float64)
            if x.shape != y.shape:
                raise ValueError(f"{benchmark}: seed {s} answered {len(x)} and {len(y)} questions")
            rows.append(x - y)
        differences = np.stack(rows)
        per_seed[benchmark] = differences.mean(axis=1)
        samples[benchmark] = _resample(differences, seed_counts, rng)
    per_seed[AVERAGE] = np.mean([per_seed[key] for key in BENCHMARKS], axis=0)
    samples[AVERAGE] = np.mean([samples[key] for key in BENCHMARKS], axis=0)

    def points(values: NDArray[np.float64]) -> tuple[float, ...]:
        return tuple(100 * float(value) for value in values)

    result: dict[str, Difference] = {}
    for key, values in per_seed.items():
        low, high = points(np.percentile(samples[key], [2.5, 97.5]))
        result[key] = Difference(
            tuple(seeds), 100 * float(values.mean()), low, high, points(values)
        )
    return result


def _resample(
    differences: NDArray[np.float64],
    seed_counts: NDArray[np.int64],
    rng: np.random.Generator,
    chunk: int = 1_000,
) -> NDArray[np.float64]:
    """The mean of differences, seeds by questions, under each resampling.

    seed_counts says how often each resampling draws each seed; the questions
    are drawn here, the same ones for every seed.
    """
    n_seeds, n_questions = differences.shape
    means = np.empty(len(seed_counts))
    for start in range(0, len(seed_counts), chunk):
        counts = seed_counts[start : start + chunk]
        drawn = rng.integers(0, n_questions, size=(len(counts), n_questions))
        # How often each resampling drew each question, by one bincount over all of them.
        offsets = n_questions * np.arange(len(counts))[:, np.newaxis]
        questions = np.bincount((drawn + offsets).ravel(), minlength=drawn.size)
        totals = questions.reshape(drawn.shape) @ differences.T
        means[start : start + len(counts)] = (counts * totals).sum(axis=1) / (n_seeds * n_questions)
    return means
