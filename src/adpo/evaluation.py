"""The paper's objective benchmarks, run through lm-evaluation-harness.

Ji, He & Gu (2024), appendix B: ARC-Challenge with 25 solved examples in the
prompt, HellaSwag with 10 and TruthfulQA with none, scored by acc_norm, acc_norm
and mc2, which lm-eval reports as the acc of its task truthfulqa_mc2. These are
the Open LLM Leaderboard's settings, so the prompts go in without a chat
template, as there.
"""

from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path
from statistics import mean
from typing import cast

from lm_eval.api.model import LM
from lm_eval.evaluator import simple_evaluate
from lm_eval.result_schema import EvalResults
from peft import AutoPeftModelForCausalLM
from transformers import PreTrainedModel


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


def load_model(model: str, *, dtype: str = "auto", device: str = "cpu") -> str | PreTrainedModel:
    """What lm-eval should benchmark: the model by its name, or a LoRA adapter on its base.

    A directory holding a LoRA adapter, as train.py writes one, is loaded
    here, on top of the base model its config names. lm-eval's own ``peft``
    setting would first resize the embeddings to the tokenizer, for Qwen2.5
    from the 151,936 rows of its config to 151,665, and score the adapter over
    another vocabulary than its base. The adapter stays a branch of its own in
    float32, so bfloat16 weights cannot round its small updates away.
    """
    if not (Path(model) / "adapter_config.json").is_file():
        return model
    adapted = AutoPeftModelForCausalLM.from_pretrained(model, dtype=dtype, device_map=device)
    # The base model, with the adapter's layers in place of the ones it adapts.
    return cast(PreTrainedModel, adapted.get_base_model()).eval()


def evaluate(lm: LM, *, limit: int | None = None) -> dict[str, EvalResults]:
    """lm-eval's full result for each benchmark, by task, with its samples.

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
            log_samples=True,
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


def per_question(results: Mapping[str, EvalResults]) -> dict[str, list[float]]:
    """Each benchmark's score on every question, in the order of lm-eval's document ids.

    Every model answers the same questions, so two models' scores pair up
    question by question, as a paired test needs; the standard errors of
    :func:`scores` treat the two as independent.
    """
    out: dict[str, list[float]] = {}
    for benchmark in BENCHMARKS:
        samples = results[benchmark.task].get("samples", {}).get(benchmark.task)
        if samples is None:
            raise KeyError(f"lm-eval returned no samples for {benchmark.task}")
        ordered = sorted(samples, key=lambda sample: sample["doc_id"])
        out[f"{benchmark.task}/{benchmark.metric}"] = [
            float(cast(Mapping[str, float], sample)[benchmark.metric]) for sample in ordered
        ]
    return out
