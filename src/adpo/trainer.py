"""ADPOTrainer: TRL's DPOTrainer with the ADPO loss, counting the labels it queries."""

import hashlib
from collections import defaultdict
from dataclasses import dataclass, field, fields
from typing import Any, cast, override

import pyarrow as pa
from datasets import Dataset
from datasets.fingerprint import Hasher
from peft import PeftModel
from torch import Tensor, nn
from transformers import (
    PreTrainedModel,
    TrainerCallback,
    TrainerControl,
    TrainerState,
    TrainingArguments,
    set_seed,
)
from transformers.trainer_utils import IntervalStrategy, enable_full_determinism
from trl.trainer.dpo_config import DPOConfig
from trl.trainer.dpo_trainer import DPOTrainer
from trl.trainer.utils import selective_log_softmax

from adpo.loss import adpo_loss

# Batch entries the collator adds for the loss, which the model must not see.
_NOT_MODEL_INPUTS = frozenset({"completion_mask", "ref_chosen_logps", "ref_rejected_logps"})
# The columns the collator builds a batch from.
_TOKENS = ("prompt_ids", "chosen_ids", "rejected_ids")
# Settings that tell the study's runs on one seed apart but never reach the
# reference log-probabilities: where a run writes, its name, the checkpoint it
# resumes from, and ADPO's loss.
_NOT_IN_REFERENCE = frozenset(
    {"output_dir", "run_name", "resume_from_checkpoint", "gamma", "pseudo_labels"}
)


@dataclass
class ADPOConfig(DPOConfig):
    """DPOConfig plus ADPO's query threshold γ.

    ADPOTrainer computes DPO's sigmoid loss itself, so the settings under which
    TRL would compute a different loss are refused here rather than ignored.
    """

    gamma: float | None = field(
        default=None,
        metadata={
            "help": "Query threshold γ on the implicit reward margin m. Pairs with |m| ≤ γ are "
            "queried, the others train on the policy's own prediction. Unset, every pair is "
            "queried, which is DPO."
        },
    )
    pseudo_labels: bool = field(
        default=True,
        metadata={
            "help": "Train the pairs that are not queried on the policy's own prediction, as ADPO "
            "does. False drops them from the gradient instead, the ablation of the paper's "
            "appendix D.1. Needs gamma."
        },
    )

    @override
    def __post_init__(self) -> None:
        super().__post_init__()
        if self.gamma is not None and self.gamma < 0:
            raise ValueError(f"gamma must not be negative, got {self.gamma}")
        if self.gamma is None and not self.pseudo_labels:
            raise ValueError("pseudo_labels=False needs gamma: without it every pair is queried")
        if (
            self.save_strategy == "steps"
            and self.save_steps >= 1
            and self.logging_steps >= 1
            and self.save_steps % self.logging_steps != 0
        ):
            raise ValueError(
                "save_steps must be a multiple of logging_steps, so that a checkpoint's log "
                "holds the labels queried up to it"
            )
        departures = {
            "loss_type": self.loss_type != ["sigmoid"],
            "loss_weights": self.loss_weights not in (None, [1.0]),
            "f_divergence_type": self.f_divergence_type != "reverse_kl",
            "ld_alpha": self.ld_alpha is not None,
            "label_smoothing": self.label_smoothing != 0,
            "use_weighting": self.use_weighting,
            "use_liger_kernel": self.use_liger_kernel,
        }
        if changed := [name for name, departs in departures.items() if departs]:
            raise ValueError(
                f"ADPOTrainer computes DPO's sigmoid loss only, leave {', '.join(changed)} at the default"
            )


class ADPOTrainer(DPOTrainer):
    """DPOTrainer whose loss queries a preference label only where the policy is unsure.

    It replaces ``DPOTrainer._compute_loss``. Policy and reference
    log-probabilities come out as TRL computes them, the loss is
    :func:`adpo.loss.adpo_loss`, and the metrics add ``queries/fraction`` per
    batch and ``queries/total``, the labels queried in training so far, which
    the last step logs too, on the logging interval or off it. A run resumed
    from a checkpoint continues the total its restored log ends with, which
    ADPOConfig makes the total at the checkpoint. With ``gamma=None`` the
    loss equals TRL's DPO loss exactly, which tests/test_trainer.py checks;
    with ``pseudo_labels=False`` only the queried pairs train.
    """

    def __init__(
        self, model: str | PreTrainedModel | PeftModel, *, args: ADPOConfig, **kwargs: Any
    ) -> None:
        # TRL wraps the model in a PEFT adapter before Trainer.__init__ seeds the
        # run, so without seeding here the adapter's random initialisation would
        # not follow the run's seed.
        if args.full_determinism:
            enable_full_determinism(args.seed)
        else:
            set_seed(args.seed)
        super().__init__(model, args=args, **kwargs)
        self.gamma = args.gamma
        self.pseudo_labels = args.pseudo_labels
        # Set at the first training step, once a resumed run has its log back.
        self.queried_labels: int | None = None
        self.add_callback(_LogLastStep())

    @override
    def _precompute_ref_logps(self, dataset: Dataset, name: str, batch_size: int) -> Dataset:
        # TRL caches the reference log-probabilities under the dataset's
        # fingerprint and the model's hash. The fingerprint holds every setting of
        # the run, since the lambda that drops the overlong pairs closes over them,
        # so a run that only writes elsewhere, or resumes, missed the cache and
        # computed them anew. Key them on what they depend on instead: the tokens,
        # pair by pair in order, the collator, the other settings and the batch.
        settings = _reference_settings(self.args)
        key = Hasher.hash((_tokens_digest(dataset), self.data_collator, settings, batch_size))
        dataset._fingerprint = key  # pyright: ignore[reportPrivateUsage]
        return super()._precompute_ref_logps(dataset, name, batch_size)

    @override
    def _compute_loss(
        self, model: nn.Module, inputs: dict[str, Tensor], return_outputs: bool
    ) -> Tensor | tuple[Tensor, Any]:
        if self.aux_loss_enabled:
            raise NotImplementedError(
                "ADPOTrainer does not add the Mixture-of-Experts auxiliary loss"
            )

        model_inputs = {k: v for k, v in inputs.items() if k not in _NOT_MODEL_INPUTS}
        outputs = model(**model_inputs, use_cache=False)
        per_token_logps = selective_log_softmax(
            cast(Tensor, outputs.logits)[..., :-1, :],
            inputs["input_ids"][..., 1:],
            row_mask=inputs["completion_mask"][..., 1:],
        )
        # The collator stacks every chosen completion above every rejected one.
        chosen_logps, rejected_logps = per_token_logps.sum(dim=1).chunk(2)

        if self.precompute_ref_logps:
            ref_chosen_logps, ref_rejected_logps = (
                inputs["ref_chosen_logps"],
                inputs["ref_rejected_logps"],
            )
        else:
            # Without a separate reference model TRL trains a PEFT adapter, and
            # compute_ref_log_probs switches it off to get the reference back.
            reference = self.model if self.ref_model is None else self.ref_model
            ref_chosen_logps, ref_rejected_logps = cast(
                tuple[Tensor, Tensor], self.compute_ref_log_probs(reference, inputs)
            )

        chosen_logratios = chosen_logps - ref_chosen_logps
        rejected_logratios = rejected_logps - ref_rejected_logps
        losses, queried = adpo_loss(
            chosen_logratios,
            rejected_logratios,
            beta=self.beta,
            gamma=self.gamma,
            pseudo_labels=self.pseudo_labels,
        )
        mode = "train" if model.training else "eval"
        self._record(
            mode, chosen_logps, rejected_logps, chosen_logratios, rejected_logratios, queried
        )

        loss = losses.mean()
        return (loss, outputs) if return_outputs else loss

    def _record(
        self,
        mode: str,
        chosen_logps: Tensor,
        rejected_logps: Tensor,
        chosen_logratios: Tensor,
        rejected_logratios: Tensor,
        queried: Tensor,
    ) -> None:
        """Append this batch's metrics, gathered over all processes, for the next log."""
        metrics = cast(dict[str, defaultdict[str, list[float]]], self._metrics)[mode]

        # gather, not gather_for_metrics: Trainer fetches all batches of a step before it
        # runs one, so in a run's last step each looks like the dataloader's last, and
        # gather_for_metrics would cut each to the size of that last batch. On several
        # processes the pairs the sampler repeats to even out the last batch train, and count.
        def gather(values: Tensor) -> Tensor:
            return cast(Tensor, self.accelerator.gather(values.detach().float()))

        chosen_rewards = gather(self.beta * chosen_logratios)
        rejected_rewards = gather(self.beta * rejected_logratios)
        metrics["rewards/chosen"].append(chosen_rewards.mean().item())
        metrics["rewards/rejected"].append(rejected_rewards.mean().item())
        metrics["rewards/accuracies"].append(
            (chosen_rewards > rejected_rewards).float().mean().item()
        )
        metrics["rewards/margins"].append((chosen_rewards - rejected_rewards).mean().item())
        metrics["logps/chosen"].append(gather(chosen_logps).mean().item())
        metrics["logps/rejected"].append(gather(rejected_logps).mean().item())

        queried = gather(queried)
        metrics["queries/fraction"].append(queried.mean().item())
        if mode == "train":
            if self.queried_labels is None:
                logged = [
                    log["queries/total"] for log in self.state.log_history if "queries/total" in log
                ]
                self.queried_labels = int(logged[-1]) if logged else 0
            self.queried_labels += int(queried.sum().item())
            metrics["queries/total"] = [float(self.queried_labels)]


def _tokens_digest(dataset: Dataset) -> str:
    """A digest of the token ids the collator batches, pair by pair in the dataset's order."""
    digest = hashlib.sha256()
    tokens = dataset.select_columns(list(_TOKENS)).with_format("arrow")
    for batch in tokens.iter(batch_size=10_000):
        for name in _TOKENS:
            column = cast(pa.ListArray, cast(pa.Table, batch).column(name).combine_chunks())
            # The lengths and the values they cover, which no slicing of the batch changes.
            digest.update(column.value_lengths().to_numpy().tobytes())
            digest.update(column.flatten().to_numpy().tobytes())
    return digest.hexdigest()


def _reference_settings(args: TrainingArguments) -> dict[str, Any]:
    """The run's settings, but those that cannot change its reference log-probabilities."""
    return {f.name: getattr(args, f.name) for f in fields(args) if f.name not in _NOT_IN_REFERENCE}


class _LogLastStep(TrainerCallback):
    """Logs the last step of a run wherever it falls.

    Trainer logs the last step only on the logging interval. Off it, the
    metrics since the last log go to Trainer's closing summary, and TRL drops
    them there when the run has just evaluated, as the study's runs do at their
    last step: the labels of their last steps were missing from the log.
    """

    @override
    def on_step_end(
        self, args: TrainingArguments, state: TrainerState, control: TrainerControl, **kwargs: Any
    ) -> None:
        if args.logging_strategy == IntervalStrategy.STEPS and state.global_step >= state.max_steps:
            control.should_log = True
