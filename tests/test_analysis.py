"""Arms from the results files, and the paired bootstrap between them."""

from typing import Any

import numpy as np
import pytest

from adpo.analysis import AVERAGE, compare, group, labels

QUESTIONS = {"arc_challenge/acc_norm": 40, "hellaswag/acc_norm": 60, "truthfulqa_mc2/acc": 20}
ARC = "arc_challenge/acc_norm"


def run(
    name: str, seed: int, scores: dict[str, list[float]] | None = None, **settings: Any
) -> dict[str, Any]:
    """A results file as scripts/train.py writes it, settings at their defaults left out."""
    record: dict[str, Any] = {
        "run": name,
        "started": "2026-10-28T10:00:00+00:00",
        "settings": {"seed": seed, "output_dir": f"runs/{name}", "run_name": name, **settings},
        "history": [{"step": 1, "queries/total": 64}, {"step": 2, "queries/total": 100}],
    }
    if scores is not None:
        record["per_question"] = scores
    return record


def queried(record: dict[str, Any], count: int) -> dict[str, Any]:
    """The record of a run whose log counts count labels."""
    return {**record, "history": [{"step": 1, "queries/total": count}]}


def answers(rng: np.random.Generator) -> dict[str, list[float]]:
    """Right or wrong on every question, at random."""
    return {name: rng.integers(0, 2, n).astype(float).tolist() for name, n in QUESTIONS.items()}


def better(
    scores: dict[str, list[float]], questions: int, sign: float = 1
) -> dict[str, list[float]]:
    """The same answers, but questions more of the ARC ones right, or wrong with sign -1."""
    arc = list(scores[ARC])
    flips = [i for i, right in enumerate(arc) if right == (0 if sign > 0 else 1)][:questions]
    assert len(flips) == questions
    for i in flips:
        arc[i] = 1.0 if sign > 0 else 0.0
    return {**scores, ARC: arc}


def test_runs_apart_in_seed_and_place_only_share_an_arm() -> None:
    records = [
        run("adpo-s1", 1, gamma=1.5),
        run("adpo-s2", 2, gamma=1.5),
        run("adpo-faster-s1", 1, gamma=1.5, learning_rate=1e-4),
        {"run": "start", "model": "the-start", "benchmarks": {}},
    ]
    arms, others = group(records)
    assert sorted(sorted(runs) for runs in arms.values()) == [[1], [1, 2]]
    assert [other["run"] for other in others] == ["start"]


def test_arms_take_their_slots_dpo_first() -> None:
    records = [
        run("no-pl", 1, gamma=1.5, pseudo_labels=False),
        run("adpo-1.5", 1, gamma=1.5),
        run("adpo-0.5", 1, gamma=0.5),
        run("adpo-1.0", 1, gamma=1.0),
        run("random", 1, train_size=30_000),
        run("dpo", 1),
    ]
    arms, _ = group(records)
    assert [arm.label for arm in arms] == [
        "DPO",
        "DPO on 30,000 random pairs",
        "ADPO, γ 0.5",
        "ADPO, γ 1.0",
        "ADPO, γ 1.5",
        "ADPO without pseudo-labels, γ 1.5",
    ]


def test_random_subsets_of_one_budget_share_an_arm_whatever_their_sizes() -> None:
    records = [
        queried(run("adpo-s1", 1, gamma=1.5), 600),
        queried(run("adpo-s2", 2, gamma=1.5), 620),
        queried(run("no-pl-s1", 1, gamma=1.5, pseudo_labels=False), 870),
        queried(run("no-pl-s2", 2, gamma=1.5, pseudo_labels=False), 860),
        run("random-610-s1", 1, train_size=610),
        run("random-630-s2", 2, train_size=630),
        run("random-885-s1", 1, train_size=885),
        run("random-875-s2", 2, train_size=875),
    ]
    arms, _ = group(records)
    subsets = {
        arm.label: {seed: record["run"] for seed, record in runs.items()}
        for arm, runs in arms.items()
        if arm.is_subset
    }
    assert subsets == {
        "DPO on 620 random pairs": {1: "random-610-s1", 2: "random-630-s2"},
        "DPO on 880 random pairs": {1: "random-885-s1", 2: "random-875-s2"},
    }


def test_a_random_subset_that_matches_no_arm_keeps_its_own() -> None:
    records = [
        queried(run("adpo-s1", 1, gamma=1.5), 600),
        run("nothing-near", 1, train_size=900),
        run("no-arm-on-its-seed", 2, train_size=610),
        run("other-settings", 1, train_size=620, learning_rate=1e-4),
    ]
    arms, _ = group(records)
    assert sorted(arm.train_size for arm in arms if arm.is_subset) == [610, 620, 900]


def test_the_newest_file_of_a_seed_counts() -> None:
    old, new = run("dpo-s1", 1), run("dpo-s1-again", 1)
    old["started"], new["started"] = "2026-10-27T00:00:00+00:00", "2026-10-28T00:00:00+00:00"
    arms, _ = group([new, old])
    assert [runs[1]["run"] for runs in arms.values()] == ["dpo-s1-again"]


def test_the_labels_are_the_last_total_logged() -> None:
    assert labels(run("adpo", 1)) == 100
    assert labels({"history": [{"step": 1, "loss": 0.7}]}) is None


def test_a_difference_on_some_questions_is_measured_pairwise() -> None:
    rng = np.random.default_rng(0)
    dpo = {seed: run("dpo", seed, answers(rng)) for seed in (1, 2)}
    # Four more of the 40 ARC questions right on both seeds, everything else alike.
    adpo = {
        seed: run("adpo", seed, better(r["per_question"], 4), gamma=1.5) for seed, r in dpo.items()
    }
    differences = compare(adpo, dpo, resamples=2_000)

    arc = differences[ARC]
    assert arc.seeds == (1, 2)
    assert arc.mean == pytest.approx(10)
    assert arc.per_seed == pytest.approx((10, 10))
    assert 0 < arc.low < 10 < arc.high
    hellaswag = differences["hellaswag/acc_norm"]
    assert (hellaswag.mean, hellaswag.low, hellaswag.high) == (0, 0, 0)
    assert differences[AVERAGE].mean == pytest.approx(10 / 3)


def test_the_interval_holds_the_spread_over_seeds() -> None:
    rng = np.random.default_rng(1)
    dpo = {seed: run("dpo", seed, answers(rng)) for seed in (1, 2)}
    # Ten points ahead on one seed and ten behind on the other: on average equal.
    adpo = {
        1: run("adpo", 1, better(dpo[1]["per_question"], 4), gamma=1.5),
        2: run("adpo", 2, better(dpo[2]["per_question"], 4, sign=-1), gamma=1.5),
    }
    arc = compare(adpo, dpo, resamples=2_000)[ARC]
    assert arc.mean == pytest.approx(0)
    assert arc.per_seed == pytest.approx((10, -10))
    assert arc.low < -5
    assert arc.high > 5


def test_only_the_seeds_both_arms_ran_are_paired() -> None:
    rng = np.random.default_rng(2)
    dpo = {seed: run("dpo", seed, answers(rng)) for seed in (2, 3)}
    adpo = {seed: run("adpo", seed, answers(rng), gamma=1.5) for seed in (1, 2)}
    assert compare(adpo, dpo, resamples=100)[AVERAGE].seeds == (2,)


def test_the_bootstrap_is_reproducible() -> None:
    rng = np.random.default_rng(3)
    dpo = {1: run("dpo", 1, answers(rng))}
    adpo = {1: run("adpo", 1, answers(rng), gamma=1.5)}
    assert compare(adpo, dpo, resamples=500) == compare(adpo, dpo, resamples=500)


def test_what_cannot_be_paired_is_refused() -> None:
    rng = np.random.default_rng(4)
    dpo = {1: run("dpo", 1, answers(rng))}
    with pytest.raises(ValueError, match="share no seed"):
        compare({2: run("adpo", 2, answers(rng), gamma=1.5)}, dpo)
    with pytest.raises(ValueError, match="no scores per question"):
        compare({1: run("adpo", 1, gamma=1.5)}, dpo)
    shorter = answers(rng)
    shorter[ARC] = shorter[ARC][:-1]
    with pytest.raises(ValueError, match="39 and 40 questions"):
        compare({1: run("adpo", 1, shorter, gamma=1.5)}, dpo)
