"""ADPOTrainer on a tiny model on the CPU: TRL's DPO without γ, fewer queries with it."""

import math
from pathlib import Path
from typing import Any, cast

import pytest
import torch
from datasets import Dataset
from peft import LoraConfig
from torch import Tensor
from transformers import AutoModelForCausalLM, PreTrainedModel
from trl.trainer.dpo_config import DPOConfig
from trl.trainer.dpo_trainer import DPOTrainer

from adpo.trainer import ADPOConfig, ADPOTrainer

# A randomly initialised Qwen2.5 of a few megabytes, the one TRL's own tests use.
TINY_MODEL = "trl-internal-testing/tiny-Qwen2ForCausalLM-2.5"


def pairs(n: int = 8) -> Dataset:
    return Dataset.from_list(
        [
            {
                "prompt": [{"role": "user", "content": f"What is {i} plus {i}?"}],
                "chosen": [{"role": "assistant", "content": f"It is {2 * i}."}],
                "rejected": [{"role": "assistant", "content": f"Probably {i}, or thereabouts."}],
            }
            for i in range(n)
        ]
    )


def settings(tmp_path: Path, **overrides: Any) -> dict[str, Any]:
    return {
        "output_dir": str(tmp_path),
        "per_device_train_batch_size": 4,
        "max_length": 64,
        "use_cpu": True,
        "seed": 0,
        **overrides,
    }


def moved_policy() -> PreTrainedModel:
    """The tiny model with every weight nudged, so that it differs from its reference.

    Policy and reference start out equal, every log-ratio is then 0 and every
    DPO loss log 2, whatever the reference computation does.
    """
    model: PreTrainedModel = AutoModelForCausalLM.from_pretrained(TINY_MODEL)
    generator = torch.Generator().manual_seed(0)
    with torch.no_grad():
        for parameter in model.parameters():
            parameter.add_(0.05 * torch.randn(parameter.shape, generator=generator))
    return model


def test_without_gamma_it_is_trls_dpo(tmp_path: Path) -> None:
    # Both trainers share the moved policy and load the reference afresh.
    policy = moved_policy()
    adpo = ADPOTrainer(policy, args=ADPOConfig(**settings(tmp_path)), train_dataset=pairs())
    dpo = DPOTrainer(policy, args=DPOConfig(**settings(tmp_path)), train_dataset=pairs())
    batch = next(iter(adpo.get_train_dataloader()))

    def loss(trainer: DPOTrainer) -> Tensor:
        assert trainer.model is not None
        return cast(Tensor, trainer.compute_loss(trainer.model, batch))

    ours = loss(adpo)
    assert ours.item() != pytest.approx(math.log(2))
    assert torch.equal(ours, loss(dpo))


@pytest.mark.parametrize(
    ("gamma", "pseudo_labels"),
    [(None, True), (1e-3, True), (1e-3, False)],
    ids=["dpo", "adpo", "adpo-without-pseudo-labels"],
)
def test_queries_are_counted(tmp_path: Path, gamma: float | None, pseudo_labels: bool) -> None:
    config = ADPOConfig(
        **settings(
            tmp_path,
            gamma=gamma,
            pseudo_labels=pseudo_labels,
            learning_rate=1e-3,
            max_steps=2,
            logging_steps=1,
        )
    )
    trainer = ADPOTrainer(TINY_MODEL, args=config, train_dataset=pairs())
    trainer.train()

    totals = [log["queries/total"] for log in trainer.state.log_history if "queries/total" in log]
    # The policy starts as the reference, every margin is 0, the first batch is all queried.
    assert totals[0] == 4
    if gamma is None:
        assert totals[1] == 8
    else:
        # One step later the margins exceed a γ this small, and labels go unqueried.
        assert totals[1] < 8


def test_the_last_step_is_logged_off_the_interval(tmp_path: Path) -> None:
    # Like the study's runs, it evaluates at its last step, before Trainer's closing log.
    config = ADPOConfig(
        **settings(tmp_path, max_steps=3, logging_steps=2, eval_strategy="steps", eval_steps=2)
    )
    trainer = ADPOTrainer(TINY_MODEL, args=config, train_dataset=pairs(12), eval_dataset=pairs(4))
    trainer.train()

    # On the interval alone the log would end at step 2, with 8 of the 12 labels.
    logged = [
        (log["step"], log["queries/total"])
        for log in trainer.state.log_history
        if "queries/total" in log
    ]
    assert logged == [(2, 8), (3, 12)]


def test_every_pair_of_the_last_step_is_counted(tmp_path: Path) -> None:
    # Eleven pairs in batches of two, four batches to a step: the second step trains a
    # full batch and a single pair, and Trainer fetches both before either trains.
    config = ADPOConfig(
        **settings(
            tmp_path,
            per_device_train_batch_size=2,
            gradient_accumulation_steps=4,
            num_train_epochs=1,
            logging_steps=1,
        )
    )
    trainer = ADPOTrainer(TINY_MODEL, args=config, train_dataset=pairs(11))
    trainer.train()

    totals = [log["queries/total"] for log in trainer.state.log_history if "queries/total" in log]
    assert totals == [8, 11]


def test_a_resumed_run_continues_its_query_count(tmp_path: Path) -> None:
    def run() -> ADPOTrainer:
        config = ADPOConfig(
            **settings(
                tmp_path,
                gamma=1e-3,
                learning_rate=1e-3,
                max_steps=2,
                logging_steps=1,
                save_strategy="steps",
                save_steps=1,
            )
        )
        return ADPOTrainer(TINY_MODEL, args=config, train_dataset=pairs())

    def totals(trainer: ADPOTrainer) -> list[float]:
        return [log["queries/total"] for log in trainer.state.log_history if "queries/total" in log]

    straight = run()
    straight.train()
    resumed = run()
    resumed.train(resume_from_checkpoint=str(tmp_path / "checkpoint-1"))

    assert len(totals(straight)) == 2
    assert totals(resumed) == totals(straight)


def lora_weights(tmp_path: Path, seed: int) -> list[Tensor]:
    """The randomly initialised half of a LoRA adapter on the tiny model, under seed."""
    trainer = ADPOTrainer(
        TINY_MODEL,
        args=ADPOConfig(**settings(tmp_path, seed=seed)),
        train_dataset=pairs(),
        peft_config=LoraConfig(r=4, lora_alpha=8, target_modules="all-linear"),
    )
    assert trainer.model is not None
    return [p.detach().clone() for n, p in trainer.model.named_parameters() if "lora_A" in n]


def test_the_seed_decides_the_adapter(tmp_path: Path) -> None:
    first, again, other = (lora_weights(tmp_path, seed) for seed in (0, 0, 1))
    assert first
    assert all(map(torch.equal, first, again))
    assert not all(map(torch.equal, first, other))


def test_runs_apart_only_in_name_or_loss_share_the_reference(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    # Where a run writes, γ and a checkpoint to resume from leave the cached
    # reference log-probabilities usable; a shorter max_length does not.
    batches = 0
    compute = ADPOTrainer.compute_ref_log_probs

    def counted(trainer: ADPOTrainer, model: Any, inputs: Any) -> Any:
        nonlocal batches
        batches += 1
        return compute(trainer, model, inputs)

    monkeypatch.setattr(ADPOTrainer, "compute_ref_log_probs", counted)
    # datasets caches only for a dataset with files behind it.
    pairs().save_to_disk(tmp_path / "pairs")

    def precompute(name: str, **overrides: Any) -> tuple[int, list[float]]:
        nonlocal batches
        batches = 0
        config = ADPOConfig(**settings(tmp_path / name, precompute_ref_log_probs=True, **overrides))
        stored = Dataset.load_from_disk(tmp_path / "pairs")
        trainer = ADPOTrainer(TINY_MODEL, args=config, train_dataset=stored)
        return batches, list(trainer.train_dataset["ref_chosen_logps"])

    computed, reference = precompute("dpo")
    assert computed == 2
    assert precompute("adpo", gamma=1.5) == (0, reference)
    assert precompute("resumed", gamma=1.5, resume_from_checkpoint="checkpoint-1") == (0, reference)
    assert precompute("shorter", max_length=48)[0] > 0


def test_config_refuses_other_losses(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="loss_type"):
        ADPOConfig(**settings(tmp_path, loss_type=["ipo"]))


def test_config_refuses_checkpoints_between_logs(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="save_steps"):
        ADPOConfig(**settings(tmp_path, save_strategy="steps", save_steps=15, logging_steps=10))


def test_config_refuses_dropping_pseudo_labels_without_gamma(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="pseudo_labels"):
        ADPOConfig(**settings(tmp_path, pseudo_labels=False))
