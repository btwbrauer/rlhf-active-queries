"""Preference pairs, split into the prompt and the two answers."""

import pytest
from datasets import Dataset

from adpo.data import ULTRAFEEDBACK_REVISION, load_pairs, split_prompt


def test_ultrafeedback_loads_at_its_pinned_revision(monkeypatch: pytest.MonkeyPatch) -> None:
    loaded: list[tuple[str, str, str | None]] = []
    question = {"role": "user", "content": "Name a prime."}
    row = {
        "chosen": [question, {"role": "assistant", "content": "7"}],
        "rejected": [question, {"role": "assistant", "content": "9"}],
    }

    def load_dataset(path: str, *, split: str, revision: str | None) -> Dataset:
        loaded.append((path, split, revision))
        return Dataset.from_list([row])

    monkeypatch.setattr("adpo.data.load_dataset", load_dataset)
    load_pairs("train_prefs")
    load_pairs("train_prefs", revision="292c16329d921287c4166934cac1a6ad1e13a6c5")
    load_pairs("train", dataset="argilla/dpo-mix-7k")

    assert [revision for _, _, revision in loaded] == [
        ULTRAFEEDBACK_REVISION,
        "292c16329d921287c4166934cac1a6ad1e13a6c5",
        None,
    ]
    assert loaded[2][:2] == ("argilla/dpo-mix-7k", "train")


def test_the_shared_turns_become_the_prompt() -> None:
    question = {"role": "user", "content": "Name a prime."}
    row = {
        "chosen": [question, {"role": "assistant", "content": "7"}],
        "rejected": [question, {"role": "assistant", "content": "9"}],
    }

    assert split_prompt(row) == {
        "prompt": [question],
        "chosen": [{"role": "assistant", "content": "7"}],
        "rejected": [{"role": "assistant", "content": "9"}],
    }


def test_pairs_with_different_prompts_are_refused() -> None:
    row = {
        "chosen": [{"role": "user", "content": "A?"}, {"role": "assistant", "content": "a"}],
        "rejected": [{"role": "user", "content": "B?"}, {"role": "assistant", "content": "b"}],
    }

    with pytest.raises(ValueError, match="differ"):
        split_prompt(row)
