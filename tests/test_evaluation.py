"""Benchmark scores read from lm-eval's results, and the models lm-eval gets to score."""

from pathlib import Path
from typing import cast

import pytest
import torch
from lm_eval.result_schema import EvalResults
from peft import LoraConfig, get_peft_model
from torch import nn
from transformers import AutoModelForCausalLM, AutoTokenizer, PreTrainedModel

from adpo.evaluation import load_model, per_question, scores

# A randomly initialised Qwen2.5 of a few megabytes, with Qwen2.5's tokenizer.
TINY_MODEL = "trl-internal-testing/tiny-Qwen2ForCausalLM-2.5"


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


def test_scores_per_question_follow_lm_evals_document_ids() -> None:
    def sampled(task: str, metric: str, by_document: list[float]) -> EvalResults:
        # lm-eval need not return the documents in order, and ARC and HellaSwag
        # report acc next to acc_norm; TruthfulQA's metric is acc itself.
        samples = [{"doc_id": i, "acc": 1 - v, metric: v} for i, v in enumerate(by_document)]
        return cast(EvalResults, {"results": {}, "samples": {task: samples[::-1]}})

    results = {
        "arc_challenge": sampled("arc_challenge", "acc_norm", [1.0, 0.0]),
        "hellaswag": sampled("hellaswag", "acc_norm", [0.0, 1.0, 1.0]),
        "truthfulqa_mc2": sampled("truthfulqa_mc2", "acc", [0.25]),
    }
    assert per_question(results) == {
        "arc_challenge/acc_norm": [1.0, 0.0],
        "hellaswag/acc_norm": [0.0, 1.0, 1.0],
        "truthfulqa_mc2/acc": [0.25],
    }


def test_a_model_without_adapter_goes_to_lm_eval_by_name(tmp_path: Path) -> None:
    assert load_model(TINY_MODEL) == TINY_MODEL
    assert load_model(str(tmp_path)) == str(tmp_path)


def embedding_rows(model: PreTrainedModel) -> int:
    return cast(nn.Embedding, model.get_input_embeddings()).num_embeddings


def saved_adapter(directory: Path) -> tuple[PreTrainedModel, int]:
    """A LoRA adapter on the tiny model, saved as train.py saves one, and its vocabulary."""
    base: PreTrainedModel = AutoModelForCausalLM.from_pretrained(TINY_MODEL, dtype=torch.float32)
    rows = embedding_rows(base)
    # Initialised at random throughout, so that the adapter changes the logits.
    config = LoraConfig(r=4, lora_alpha=8, target_modules="all-linear", init_lora_weights=False)
    adapted = get_peft_model(base, config)
    adapted.save_pretrained(str(directory))
    AutoTokenizer.from_pretrained(TINY_MODEL).save_pretrained(directory)
    return cast(PreTrainedModel, adapted), rows


def test_an_adapter_is_scored_on_its_base_over_the_bases_vocabulary(tmp_path: Path) -> None:
    adapted, rows = saved_adapter(tmp_path)
    # Like Qwen2.5 itself, the tiny model has more embedding rows than tokens,
    # which lm-eval's peft setting would cut.
    assert len(AutoTokenizer.from_pretrained(TINY_MODEL)) < rows

    model = load_model(str(tmp_path), dtype="float32")
    assert not isinstance(model, str)
    assert embedding_rows(model) == rows

    plain = AutoModelForCausalLM.from_pretrained(TINY_MODEL, dtype=torch.float32)
    ids = torch.tensor([[1, 2, 3, 4]])
    with torch.no_grad():
        expected = adapted(input_ids=ids).logits
        base = plain(input_ids=ids).logits
        logits = model(input_ids=ids).logits
    assert torch.allclose(logits, expected)
    assert not torch.allclose(logits, base)


def test_the_adapter_stays_in_float32_on_a_bfloat16_base(tmp_path: Path) -> None:
    saved_adapter(tmp_path)
    model = load_model(str(tmp_path), dtype="bfloat16")
    assert not isinstance(model, str)

    dtypes = {name: parameter.dtype for name, parameter in model.named_parameters()}
    adapter = {dtype for name, dtype in dtypes.items() if "lora_" in name}
    base = {dtype for name, dtype in dtypes.items() if "lora_" not in name}
    assert adapter == {torch.float32}
    assert base == {torch.bfloat16}
