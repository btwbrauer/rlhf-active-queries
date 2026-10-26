"""Train DPO or ADPO on preference pairs, as one YAML file describes the run.

    uv run python scripts/train.py --config configs/smoke-adpo.yaml

Every field of PairsArguments below, of ADPOConfig and of TRL's ModelConfig
can be set in the YAML file and overridden on the command line, for example
``--gamma 1.5``. The run's log ends up in <output_dir>/trainer_state.json, and
in MLflow when the config says ``report_to: mlflow``. Its record for the group,
settings, commit, hardware and curves, goes to results/<name>-<start>.json.
"""

import os
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, cast

from datasets import Dataset
from trl.scripts.utils import TrlParser
from trl.trainer.model_config import ModelConfig
from trl.trainer.utils import get_peft_config, get_quantization_config

from adpo.data import ULTRAFEEDBACK, load_pairs
from adpo.results import changed, now, provenance, record_training
from adpo.tracking import experiment
from adpo.trainer import ADPOConfig, ADPOTrainer


@dataclass
class PairsArguments:
    """Which preference pairs to train and evaluate on."""

    dataset: str = ULTRAFEEDBACK
    dataset_revision: str | None = field(
        default=None,
        metadata={"help": "A revision of dataset; unset, UltraFeedback's pinned one in adpo.data."},
    )
    train_split: str = "train_prefs"
    train_size: int | None = field(
        default=None, metadata={"help": "Pairs drawn from train_split, all of them when unset."}
    )
    eval_split: str = "test_prefs"
    eval_size: int | None = field(
        default=None, metadata={"help": "Pairs drawn from eval_split, all of them when unset."}
    )


def main() -> None:
    # TRL types this list as Iterable[NewType(Any)], which no class satisfies.
    dataclass_types: list[Any] = [PairsArguments, ADPOConfig, ModelConfig]
    parser = TrlParser(dataclass_types)
    pairs_args, training_args, model_args = cast(
        tuple[PairsArguments, ADPOConfig, ModelConfig], parser.parse_args_and_config()
    )
    if model_args.model_name_or_path is None:
        raise ValueError("model_name_or_path is required")
    if training_args.output_dir is None:
        raise ValueError("output_dir is required")
    output_dir = Path(training_args.output_dir)
    # The commit the code was just imported from, for the record at the end.
    started, source = now(), provenance()

    # One MLflow experiment for the project, which transformers' callback reads
    # from the environment, and one run per output directory, named after it.
    # Without MLFLOW_TRACKING_URI, MLflow writes to mlflow.db in the working
    # directory, which `just mlflow` shows.
    os.environ["MLFLOW_EXPERIMENT_NAME"] = experiment()
    name = training_args.run_name = training_args.run_name or output_dir.name

    model_init_kwargs: dict[str, Any] = {
        "revision": model_args.model_revision,
        "dtype": model_args.dtype,
        "attn_implementation": model_args.attn_implementation,
    }
    if isinstance(training_args.model_init_kwargs, dict):
        model_init_kwargs.update(training_args.model_init_kwargs)
    training_args.model_init_kwargs = model_init_kwargs

    def pairs(split: str, size: int | None) -> Dataset:
        return load_pairs(
            split,
            size=size,
            seed=training_args.seed,
            dataset=pairs_args.dataset,
            revision=pairs_args.dataset_revision,
        )

    trainer = ADPOTrainer(
        model_args.model_name_or_path,
        args=training_args,
        train_dataset=pairs(pairs_args.train_split, pairs_args.train_size),
        eval_dataset=None
        if training_args.eval_strategy == "no"
        else pairs(pairs_args.eval_split, pairs_args.eval_size),
        quantization_config=get_quantization_config(model_args),
        peft_config=get_peft_config(model_args),
    )
    trainer.train(resume_from_checkpoint=training_args.resume_from_checkpoint)
    trainer.save_state()
    trainer.save_model(training_args.output_dir)

    # The record git shares: results/<name>-<start>.json, see adpo/results.py.
    if trainer.is_world_process_zero():
        record_training(
            output_dir,
            name=name,
            settings={
                **changed(asdict(pairs_args), PairsArguments),
                **changed(training_args.to_dict(), ADPOConfig),
                **changed(asdict(model_args), ModelConfig),
            },
            history=trainer.state.log_history,
            started=started,
            source=source,
        )


if __name__ == "__main__":
    main()
