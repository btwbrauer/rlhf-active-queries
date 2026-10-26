"""Benchmark a model the way Ji, He & Gu (2024) do, with lm-evaluation-harness.

    uv run python scripts/evaluate.py --model runs/smoke-adpo
    uv run python scripts/evaluate.py --model alignment-handbook/zephyr-7b-sft-full

The model is a directory that train.py wrote, or a checkpoint on the Hugging
Face Hub; a directory with a LoRA adapter is benchmarked on top of its base
model. lm-eval's results go to runs/<name>/eval/. The scores, overall and per
question, join the results file of the run that trained the model, and its run
in MLflow; a model from the Hub gets a file and a run of its own. ``--limit
20`` scores only the first 20 questions of each benchmark, as a smoke test,
and records nothing, since such scores compare with nothing.
"""

import json
from dataclasses import dataclass, field
from importlib.metadata import version
from pathlib import Path
from typing import Any, cast

import torch
from lm_eval.models.huggingface import HFLM
from lm_eval.utils import handle_non_serializable
from trl.scripts.utils import TrlParser

from adpo.evaluation import BENCHMARKS, evaluate, load_model, per_question, scores
from adpo.results import record_benchmarks
from adpo.tracking import log_scores


@dataclass
class EvalArguments:
    """Which model to benchmark, and how."""

    model: str = field(
        metadata={"help": "A directory train.py wrote, or a model on the Hugging Face Hub."}
    )
    dtype: str = field(
        default="auto", metadata={"help": "auto keeps the dtype the checkpoint was saved in."}
    )
    batch_size: str = field(
        default="auto", metadata={"help": "auto takes the largest batch that fits."}
    )
    device: str | None = field(
        default=None, metadata={"help": "cuda, mps or cpu; unset, the first that is there."}
    )
    limit: int | None = field(
        default=None, metadata={"help": "Questions per benchmark, all of them when unset."}
    )


def available_device() -> str:
    if torch.cuda.is_available():
        return "cuda"
    if torch.backends.mps.is_available():
        return "mps"
    return "cpu"


def main() -> None:
    # TRL types this list as Iterable[NewType(Any)], which no class satisfies.
    dataclass_types: list[Any] = [EvalArguments]
    (args,) = cast(tuple[EvalArguments], TrlParser(dataclass_types).parse_args_and_config())
    name = Path(args.model).name
    device = args.device or available_device()

    # lm-eval's model registry hides HFLM's parameters from type checkers, and
    # this, its own way to build a model from settings, keeps the types intact.
    # A model loaded here goes in as it is, with the tokenizer saved beside its
    # adapter.
    model = load_model(args.model, dtype=args.dtype, device=device)
    settings: dict[str, Any] = (
        {"pretrained": model, "dtype": args.dtype, "device": device}
        if isinstance(model, str)
        else {"pretrained": model, "tokenizer": args.model}
    )
    lm = HFLM.create_from_arg_obj({**settings, "batch_size": args.batch_size})
    results = evaluate(lm, limit=args.limit)

    out = Path("runs") / name / "eval"
    out.mkdir(parents=True, exist_ok=True)
    for task, result in results.items():
        # The samples repeat every prompt in full, over a hundred megabytes for
        # HellaSwag; the scores per question go to the results file instead.
        kept = {key: value for key, value in result.items() if key != "samples"}
        text = json.dumps(kept, indent=2, default=handle_non_serializable)
        (out / f"{task}.json").write_text(text)

    summary = scores(results)
    for b in BENCHMARKS:
        key = f"{b.task}/{b.metric}"
        print(f"{key:24} {100 * summary[key]:6.2f} ± {100 * summary[f'{key}_stderr']:.2f}")
    print(f"{'average':24} {100 * summary['benchmarks/average']:6.2f}")

    if args.limit is None:
        evaluation = {"lm_eval": version("lm_eval"), "dtype": args.dtype}
        record_benchmarks(args.model, summary, evaluation, per_question=per_question(results))
        log_scores(name, summary, {f"eval.{key}": value for key, value in evaluation.items()})


if __name__ == "__main__":
    main()
