"""Benchmark scores read from lm-eval's results, without running a model."""

from typing import cast

import pytest
from lm_eval.result_schema import EvalResults

from adpo.evaluation import scores


def result(task: str, metrics: dict[str, float]) -> EvalResults:
    return cast(EvalResults, {"results": {task: {"name": task, "alias": task, **metrics}}})


def test_each_benchmark_contributes_its_own_metric_to_the_average() -> None:
    # ARC and HellaSwag report acc next to acc_norm, and acc must not be taken for it.
    results = {
        "arc_challenge": result(
            "arc_challenge",
            {"acc,none": 0.0, "acc_norm,none": 0.5, "acc_norm_stderr,none": 0.01},
        ),
        "hellaswag": result(
            "hellaswag",
            {"acc,none": 0.0, "acc_norm,none": 0.8, "acc_norm_stderr,none": 0.02},
        ),
        "truthfulqa_mc2": result("truthfulqa_mc2", {"acc,none": 0.4, "acc_stderr,none": 0.03}),
    }
    out = scores(results)
    assert out["arc_challenge/acc_norm"] == 0.5
    assert out["hellaswag/acc_norm_stderr"] == 0.02
    assert out["truthfulqa_mc2/acc"] == 0.4
    assert out["benchmarks/average"] == pytest.approx((0.5 + 0.8 + 0.4) / 3)
