"""Preference pairs, in the shape TRL's DPOTrainer takes them."""

from typing import Any

from datasets import Dataset, load_dataset

# The paper's dataset for Zephyr-β, and the one the alignment handbook trains on.
ULTRAFEEDBACK = "HuggingFaceH4/ultrafeedback_binarized"

Messages = list[dict[str, str]]


def load_pairs(
    split: str, *, size: int | None = None, seed: int = 0, dataset: str = ULTRAFEEDBACK
) -> Dataset:
    """``size`` preference pairs from ``split``, drawn at random with ``seed``, or all of them.

    Each row of the binarized UltraFeedback holds the conversation twice, once
    ending in the chosen and once in the rejected answer. TRL wants the prompt
    apart, so each row becomes ``prompt``, ``chosen`` and ``rejected``, all in
    chat format.
    """
    pairs = load_dataset(dataset, split=split)
    if size is not None:
        pairs = pairs.shuffle(seed=seed).select(range(size))
    return pairs.map(split_prompt, remove_columns=pairs.column_names)


def split_prompt(row: dict[str, Any]) -> dict[str, Messages]:
    """Separate the turns both conversations share from the two final answers."""
    chosen: Messages = row["chosen"]
    rejected: Messages = row["rejected"]
    if chosen[:-1] != rejected[:-1]:
        raise ValueError("chosen and rejected differ before their final answers")
    return {"prompt": chosen[:-1], "chosen": chosen[-1:], "rejected": rejected[-1:]}
