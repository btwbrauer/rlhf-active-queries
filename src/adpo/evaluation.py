"""The paper's objective benchmarks, run through lm-evaluation-harness.

Ji, He & Gu (2024), appendix B: ARC-Challenge with 25 solved examples in the
prompt, HellaSwag with 10 and TruthfulQA with none, scored by acc_norm, acc_norm
and mc2, which lm-eval reports as the acc of its task truthfulqa_mc2. These are
the Open LLM Leaderboard's settings, so the prompts go in without a chat
template, as there.
"""

from collections.abc import Mapping
from dataclasses import dataclass
from statistics import mean

from lm_eval.api.model import LM
from lm_eval.evaluator import simple_evaluate
from lm_eval.result_schema import EvalResults


@dataclass(frozen=True)
class Benchmark:
    task: str
    num_fewshot: int
    metric: str


BENCHMARKS = (
    Benchmark("arc_challenge", 25, "acc_norm"),
    Benchmark("hellaswag", 10, "acc_norm"),
    Benchmark("truthfulqa_mc2", 0, "acc"),
)


def evaluate(lm: LM, *, limit: int | None = None) -> dict[str, EvalResults]:
    """lm-eval's full result for each benchmark, by task.

    ``limit`` scores only the first that many questions of each benchmark, for
    a smoke test. The few-shot examples are drawn with lm-eval's fixed seeds,
    so a rerun on the same model gives the same numbers.
    """
    results: dict[str, EvalResults] = {}
    for benchmark in BENCHMARKS:
        result = simple_evaluate(
            model=lm,
            tasks=[benchmark.task],
            num_fewshot=benchmark.num_fewshot,
            limit=limit,
            log_samples=False,
        )
        if result is None:
            raise RuntimeError("lm-eval returned no result: run the evaluation as one process")
        results[benchmark.task] = result
    return results


def scores(results: Mapping[str, EvalResults]) -> dict[str, float]:
    """Each benchmark's score and its standard error, and their mean, as the paper averages them."""
    out: dict[str, float] = {}
    for benchmark in BENCHMARKS:
        result = results[benchmark.task]
        if "results" not in result:
            raise KeyError(f"lm-eval returned no scores for {benchmark.task}")
        task = result["results"][benchmark.task]
        out[f"{benchmark.task}/{benchmark.metric}"] = float(task[f"{benchmark.metric},none"])
        out[f"{benchmark.task}/{benchmark.metric}_stderr"] = float(
            task[f"{benchmark.metric}_stderr,none"]
        )
    out["benchmarks/average"] = mean(out[f"{b.task}/{b.metric}"] for b in BENCHMARKS)
    return out
